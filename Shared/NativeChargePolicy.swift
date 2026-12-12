import Foundation

/// PowerUI uses the macOS percentage, and can discharge toward a lower
/// target. Keep the requested ceiling separate from a temporary AC hold.
public struct NativeChargePolicy {
    private var deferred: Int?
    private var pause: Int?
    private var sleep: Int?
    public init() {}

    public mutating func target(_ policy: ChargingPowerPolicy, displayed: Int, connected: Bool) -> Int? {
        guard policy.managed, (10...100).contains(policy.chargeCeiling),
              (0...100).contains(displayed) else { return nil }
        let limit = policy.chargeCeiling
        guard connected else {
            self = Self()
            return limit
        }
        if !policy.sleeping || !policy.stopWhileSleeping { sleep = nil }
        if !policy.adapterHold { pause = nil }
        if displayed < 10 {
            self = Self()
            return policy.adapterHold || (policy.sleeping && policy.stopWhileSleeping) ? 10 : limit
        }
        if policy.sleeping && policy.stopWhileSleeping {
            if sleep == nil { sleep = displayed }
            return sleep
        }
        if policy.adapterHold {
            if pause == nil { pause = displayed }
            return pause
        }
        // Only an explicit discharge request may select a lower target on AC.
        if !policy.adapter || displayed <= limit {
            deferred = nil
            return limit
        }
        if deferred == nil || deferred! <= limit || (deferred == 100 && displayed < 100) {
            deferred = displayed
        }
        return deferred
    }
}

public struct NativeLimitStatus: Codable, Equatable, Sendable {
    public let target: Int
    public let registered: Bool
    public let fullChargeOverride: Bool
    public init(target: Int, registered: Bool, fullChargeOverride: Bool) {
        self.target = target
        self.registered = registered
        self.fullChargeOverride = fullChargeOverride
    }
}

public enum NativeLimitRegistration {
    /// pmset emits an OpenStep property list. A failed/unknown response must
    /// never be interpreted as a successful release.
    public static func targets(_ output: String) throws -> [Int] {
        let text = output.trimmingCharacters(in: .whitespacesAndNewlines)
        if text == "No battery level limits set" { return [] }
        let prefix = "Battery level limits:"
        guard text.hasPrefix(prefix), text.utf8.count <= 65536,
              let items = try PropertyListSerialization.propertyList(
                from: Data(text.dropFirst(prefix.count).utf8), format: nil) as? [[String: Any]]
        else { throw CocoaError(.propertyListReadCorrupt) }
        return try items.compactMap { item in
            guard let reason = item["chargeSocLimitReason"] as? String, !reason.isEmpty,
                  let terminated = item["Terminated"] as? String, ["0", "1"].contains(terminated),
                  let value = item["chargeSocLimitSoc"] as? String, let limit = Int(value),
                  (1...100).contains(limit) else { throw CocoaError(.propertyListReadCorrupt) }
            return reason == "manualChargeLimit" && terminated == "0" ? limit : nil
        }
    }
}
