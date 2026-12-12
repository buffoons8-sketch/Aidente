import Foundation
import AidenteShared
import Darwin
import smc_power
#if SWIFT_PACKAGE
import NativePowerUI
#endif

enum NativeLimitError: String, LocalizedError {
    case unavailable = "系统原生充电控制不可用，已保留外接供电"
    case invalid = "无法确认系统原有充电上限，未覆盖设置"
    case saving = "无法保存或读回系统充电上限"
    case verification = "系统充电目标尚未确认，请检查电源状态"
    case recovery = "恢复系统充电上限失败，原设置备份已保留"
    var errorDescription: String? { rawValue }
}

/// Accessed only on the daemon's serial power queue. No fixed plist paths,
/// service restarts or changes to other power preferences.
final class NativeChargeController {
    private let domain = "com.apple.smartcharging.topoffprotection" as CFString
    private let feature = "MCLFeatureState" as CFString
    private let limit = "mclLimitValue" as CFString
    private let snapshotKey = "nativeLimitBeforeAidente.v1"
    private let store: UserDefaults
    private var lastRequest: Int?
    private var lastCheck: Date = .distantPast
    private var lastStatus: NativeLimitStatus?
    private var policy = NativeChargePolicy()

    init(store: UserDefaults) { self.store = store }

    private struct Settings: Codable, Equatable {
        var enabled: Int?
        var value: Int?
        var active: Int { enabled == 1 ? (value ?? -1) : 0 }
        var valid: Bool {
            (enabled == nil || enabled == 0 || enabled == 1) &&
            (value == nil || (1...100).contains(value!)) && active >= 0
        }
    }

    private func preferences() throws -> Settings {
        guard geteuid() == 0, ProcessInfo.processInfo.operatingSystemVersion.majorVersion == 27,
              CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        else { throw NativeLimitError.unavailable }
        func number(_ key: CFString) throws -> Int? {
            guard let object = CFPreferencesCopyValue(key, domain, kCFPreferencesCurrentUser,
                                                       kCFPreferencesAnyHost) else { return nil }
            guard let number = object as? NSNumber, number.doubleValue == Double(number.intValue)
            else { throw NativeLimitError.invalid }
            return number.intValue
        }
        let result = try Settings(enabled: number(feature), value: number(limit))
        guard result.valid else { throw NativeLimitError.invalid }
        return result
    }

    private func save(_ settings: Settings) throws {
        guard settings.valid, geteuid() == 0 else { throw NativeLimitError.invalid }
        CFPreferencesSetValue(limit, settings.value.map { NSNumber(value: $0) },
                              domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        CFPreferencesSetValue(feature, settings.enabled.map { NSNumber(value: $0) },
                              domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost),
              notify_post("com.apple.smartcharging.defaultschanged") == 0,
              try preferences() == settings else { throw NativeLimitError.saving }
    }

    private func registrations() throws -> [Int] {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        task.arguments = ["-g", "battlimit"]
        task.environment = ["LC_ALL": "C", "PATH": "/usr/bin:/bin"]
        let output = Pipe()
        task.standardOutput = output
        task.standardError = FileHandle.nullDevice
        try task.run()
        let timeout = DispatchWorkItem { if task.isRunning { task.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 1, execute: timeout)
        defer { timeout.cancel() }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        guard task.terminationStatus == 0 else { throw NativeLimitError.verification }
        return try NativeLimitRegistration.targets(String(decoding: data, as: UTF8.self))
    }

    private func set(_ wanted: Settings) throws {
        let previous = try preferences()
        let active = Int(AidenteReadLimit())
        guard active >= 0 else { throw NativeLimitError.unavailable }
        if (active > 0) != (wanted.active > 0) {
            guard AidenteSwitchLimit(wanted.active > 0 ? 1 : 0) == 0 else {
                throw NativeLimitError.saving
            }
        }
        if previous != wanted || active != wanted.active { try save(wanted) }
        for _ in 0..<8 {
            if AidenteReadLimit() == Int32(wanted.active), try preferences() == wanted { return }
            Thread.sleep(forTimeInterval: 0.075)
        }
        throw NativeLimitError.verification
    }

    func apply(_ request: ChargingPowerPolicy, displayed: Int, connected: Bool) throws -> NativeLimitStatus {
        guard let target = policy.target(request, displayed: displayed, connected: connected) else {
            throw NativeLimitError.invalid
        }
        if lastRequest == target, let lastStatus, !request.sleeping,
           Date().timeIntervalSince(lastCheck) < (lastStatus.registered ? 12 : 3) {
            return lastStatus
        }
        let old = try preferences()
        if let data = store.data(forKey: snapshotKey) {
            guard let backup = try? JSONDecoder().decode(Settings.self, from: data), backup.valid
            else { throw NativeLimitError.invalid }
        } else {
            guard Int(AidenteReadLimit()) == old.active else { throw NativeLimitError.invalid }
            let before = try registrations()
            guard before.allSatisfy({ $0 == old.active }) else { throw NativeLimitError.invalid }
            store.set(try JSONEncoder().encode(old), forKey: snapshotKey)
            guard store.synchronize() else { throw NativeLimitError.saving }
        }
        let wanted = target == 100 ? Settings(enabled: 0, value: old.value)
                                   : Settings(enabled: 1, value: target)
        do {
            try set(wanted)
        } catch {
            lastRequest = nil
            do { try set(old) } catch { throw NativeLimitError.recovery }
            throw error
        }
        let rows = try registrations()
        let confirmed = target == 100 ? rows.isEmpty : !rows.isEmpty && rows.allSatisfy { $0 == target }
        let result = NativeLimitStatus(target: target, registered: confirmed,
                                       fullChargeOverride: AidenteFullChargeOverride() == 1)
        lastRequest = target
        lastCheck = Date()
        lastStatus = result
        return result
    }

    func restore() throws {
        lastRequest = nil
        lastStatus = nil
        policy = NativeChargePolicy()
        guard let data = store.data(forKey: snapshotKey) else { return }
        let original = try JSONDecoder().decode(Settings.self, from: data)
        guard original.valid else { throw NativeLimitError.recovery }
        try set(original)
        for _ in 0..<8 {
            let rows = try registrations()
            if rows.allSatisfy({ $0 == original.active }) &&
                (original.active == 0 || !rows.isEmpty || (try? SMCBattery.physicalExternalPowerConnected()) == false) {
                store.removeObject(forKey: snapshotKey)
                guard store.synchronize() else { throw NativeLimitError.recovery }
                return
            }
            Thread.sleep(forTimeInterval: 0.1)
        }
        throw NativeLimitError.recovery
    }
}
