import Foundation
import AidenteShared
import smc_power
import SMCKit

final class SimulatedFirmware: FirmwareLimitRegisters {
    var state = FirmwareChargeLimitState(activation: 0, lower: 0, upper: 0)
    var operations: [String] = []
    var failNextLowerWrite = false
    var ignoreActivation = false
    var denyWrites = false
    func readActivation() throws -> UInt8 { state.activation }
    func readLower() throws -> UInt32 { state.lower }
    func readUpper() throws -> UInt32 { state.upper }
    func writeActivation(_ value: UInt8) throws {
        if denyWrites { throw SMCError.notPrivileged }
        operations.append("active=\(value)")
        if !ignoreActivation { state.activation = value }
    }
    func writeLower(_ value: UInt32) throws {
        operations.append("lower=\(value)")
        if failNextLowerWrite {
            failNextLowerWrite = false
            throw SMCBatteryError.stateVerificationFailed
        }
        state.lower = value
    }
    func writeUpper(_ value: UInt32) throws {
        operations.append("upper=\(value)")
        state.upper = value
    }
}

final class SimulatedBattery: BatteryPowerControlling {
    let capabilities: BatteryCapabilities
    init(capabilities: BatteryCapabilities = BatteryCapabilities(inhibitChargeControl: true, forceDischargeControl: true)) {
        self.capabilities = capabilities
    }
    var inhibited = false
    var discharging = false
    var ignoreWrites = false
    var writes: [String] = []
    func getChargingInhibited() throws -> Bool { inhibited }
    func getForceDischarging() throws -> Bool { discharging }
    func setChargingInhibited(_ value: Bool) throws {
        writes.append("inhibit=\(value)")
        if !ignoreWrites { inhibited = value }
    }
    func setForceDischarging(_ value: Bool) throws {
        writes.append("discharge=\(value)")
        if !ignoreWrites {
            discharging = value
            if value { inhibited = false } // Actual SMC coupling.
        }
    }
}

@main struct ChargingRegressionTests {
    static func main() throws {
        var checks = 0
        func check(_ condition: @autoclosure () -> Bool, _ name: String) {
            precondition(condition(), name)
            checks += 1
        }
        let oldRegistry: [String: Any] = ["AppleRawCurrentCapacity": 3279, "AppleRawMaxCapacity": 6000]
        let newRegistry: [String: Any] = ["BatteryData": ["AppleRawCurrentCapacity": 3279, "AppleRawMaxCapacity": 6000]]
        check(BatteryRegistryValues.rawPercentage(in: oldRegistry) == 54.65, "Legacy raw battery layout remains usable")
        check(BatteryRegistryValues.rawPercentage(in: newRegistry) == 54.65, "macOS 27.2 nested raw battery layout remains usable")
        check(BatteryRegistryValues.rawPercentage(in: [:]) == nil, "Missing raw capacity is not zero percent")
        check(BatteryRegistryValues.physicalAdapterConnected(raw: Data([4])) == true, "Observed port 04 remains physically connected while CHIE cuts power")
        check(BatteryRegistryValues.physicalAdapterConnected(raw: Data([255])) == false, "Observed signed ff means cable unplugged")
        check(BatteryRegistryValues.physicalAdapterConnected(raw: Data([0])) == false, "Port zero is not a physical connection")
        check(BatteryRegistryValues.physicalAdapterConnected(raw: Data()) == nil, "Absent cable telemetry falls back instead of inventing state")
        check(BatteryRegistryValues.nestedTemperatureCelsius(["Temperature": 2750]) == 27.5,
              "New pack temperature uses centi-Celsius, verified against TB0T")
        check(BatteryRegistryValues.nestedTemperatureCelsius(["Temperature": 3150]) == 31.5,
              "Nested temperature must not use the old decikelvin conversion")
        check(BatteryRegistryValues.nestedTemperatureCelsius([:]) == nil, "Missing temperature is not zero degrees")
        check(BatteryRegistryValues.nestedTemperatureCelsius(["Temperature": Double.nan]) == nil, "Invalid temperature is not accepted")
        check(BatteryRegistryValues.rawPercentage(in: ["BatteryData": ["AppleRawCurrentCapacity": 1, "AppleRawMaxCapacity": 0]]) == nil,
              "Invalid full capacity must fail safe")
        var normal = ChargeLimitPolicy()
        var firmwareHold = FirmwareHoldPolicy()
        check(firmwareHold.upper(charging: false, ceiling: 60, percentage: 90) == 90, "Above-target hold must not force discharge to configured ceiling")
        check(firmwareHold.upper(charging: false, ceiling: 60, percentage: 55) == 90, "Polling must not chase declining capacity")
        check(firmwareHold.upper(charging: true, ceiling: 80, percentage: 50) == 80, "Resume restores target")
        check(firmwareHold.upper(charging: false, ceiling: 80, percentage: 50) == 50, "Manual pause captures current capacity")
        check(firmwareHold.upper(charging: false, ceiling: 80, percentage: 49) == 50, "Manual hold remains stable")
        firmwareHold.adapterDisconnected()
        check(firmwareHold.upper(charging: false, ceiling: 80, percentage: 45) == 45,
              "Reconnection captures current capacity instead of an obsolete pre-disconnect hold")
        var reached = FirmwareHoldPolicy()
        check(reached.upper(charging: true, ceiling: 60, percentage: 59) == 60, "Below limit still charges to configured limit")
        check(reached.upper(charging: false, ceiling: 60, percentage: 60) == 60, "Reaching limit must hold without raising target")
        check(reached.upper(charging: false, ceiling: 60, percentage: 59) == 60, "Hold must not ratchet down with discharge")
        check(reached.upper(charging: false, ceiling: 50, percentage: 60) == 60, "Lowering target must not discharge battery")
        check(reached.lower(rechargeBelow: 40, upper: 60) == 40, "Capture lower threshold with the hold")
        for target in [23, 60, 35, 50, 20] {
            check(reached.upper(charging: false, ceiling: target, percentage: 59) == 60,
                  "Dragging a paused target must not recapture a rounded-down battery level")
            check(reached.lower(rechargeBelow: max(0, target - 10), upper: 60) == 40,
                  "Dragging must not rewrite the lower endpoint either")
        }
        _ = reached.upper(charging: true, ceiling: 80, percentage: 59)
        check(reached.upper(charging: false, ceiling: 80, percentage: 80) == 80,
              "A new charge cycle captures a new upper threshold")
        check(reached.lower(rechargeBelow: 70, upper: 80) == 70,
              "A new charge cycle applies the latest lower threshold")
        var fractionalHold = FirmwareHoldPolicy()
        check(fractionalHold.upper(charging: false, ceiling: 60, percentage: 54.663355) == 55,
              "The observed 54.66% battery must not get a 54% discharge ceiling")
        check(fractionalHold.upper(charging: false, ceiling: 50, percentage: 54.32) == 55,
              "Rounded hold remains stable when changing the target or reading")
        fractionalHold.adapterDisconnected()
        check(fractionalHold.upper(charging: false, ceiling: 100, percentage: 99.99) == 100,
              "A near-full battery rounds safely to the maximum firmware percentage")
        for percentage in [0.0, 0.1, 20.01, 54.66, 59.999, 60.0, 73.5, 99.999, 100.0] {
            var captured = FirmwareHoldPolicy()
            let upper = captured.upper(charging: false, ceiling: 60, percentage: percentage)
            check(Double(upper) >= percentage && upper <= 100,
                  "A freshly captured hold never places the ceiling below fractional capacity")
        }
        var awake = ChargingPowerPolicy()
        awake.managed = true
        awake.charging = false
        awake.chargeCeiling = 60
        awake.rechargeBelow = 50
        awake.stopWhileSleeping = true
        var separated = FirmwarePowerPolicy()
        check(separated.target(policy: awake, percentage: 74.25, externalConnected: true)
                == .interval(lower: 50, upper: 75), "Capture an awake fractional hold")
        var sleepRequest = awake
        sleepRequest.sleeping = true
        check(separated.target(policy: sleepRequest, percentage: 54.66, externalConnected: true)
                == .interval(lower: 50, upper: 55), "Sleep captures an independent safe boundary")
        check(separated.target(policy: sleepRequest, percentage: 54.32, externalConnected: true)
                == .interval(lower: 50, upper: 55), "Dark-wake/watchdog does not lower the sleep boundary")
        check(separated.target(policy: awake, percentage: 54.32, externalConnected: true)
                == .interval(lower: 50, upper: 75), "Wake restores the saved awake interval, not sleep's lower boundary")
        check(separated.target(policy: sleepRequest, percentage: 53.5, externalConnected: true)
                == .interval(lower: 50, upper: 54), "The next sleep session captures fresh capacity")
        _ = separated.target(policy: awake, percentage: 52.5, externalConnected: false)
        check(separated.target(policy: awake, percentage: 52.5, externalConnected: true)
                == .interval(lower: 50, upper: 53), "Unplugging discards obsolete awake and sleep holds")
        var chargingRequest = awake
        chargingRequest.charging = true
        var sleepDuringCharging = FirmwarePowerPolicy()
        check(sleepDuringCharging.target(policy: chargingRequest, percentage: 54.66, externalConnected: true)
                == .interval(lower: 50, upper: 60), "Normal charging retains the configured 60% ceiling")
        var chargingSleep = chargingRequest
        chargingSleep.sleeping = true
        check(sleepDuringCharging.target(policy: chargingSleep, percentage: 54.66, externalConnected: true)
                == .interval(lower: 50, upper: 55), "Sleep while charging uses a fractional safe hold")
        check(sleepDuringCharging.target(policy: chargingRequest, percentage: 54.32, externalConnected: true)
                == .interval(lower: 50, upper: 60), "Fresh awake charge request restores configured limits")
        check(sleepDuringCharging.target(policy: chargingSleep, percentage: 57.2, externalConnected: true)
                == .interval(lower: 50, upper: 58), "Charging wake also resets the previous sleep snapshot")
        chargingRequest.chargeCeiling = 100
        chargingRequest.rechargeBelow = 98
        check(sleepDuringCharging.target(policy: chargingRequest, percentage: 54.66, externalConnected: true)
                == .unlimited, "Only an actual charge-to-full request permits unlimited charging")
        var pausedAtFull = chargingRequest
        pausedAtFull.charging = false
        check(sleepDuringCharging.target(policy: pausedAtFull, percentage: 54.66, externalConnected: true)
                == .interval(lower: 53, upper: 55), "A pause never disables the firmware limit")
        var flow = ChargeHoldVerification()
        check(flow.sample(batteryPower: -20) == .pending, "Single discharge sample may be transient")
        check(flow.sample(batteryPower: -18) == .pending, "Require sustained discharge")
        check(flow.sample(batteryPower: -19) == .discharging, "AC attached must not hide sustained discharge")
        check(flow.sample(batteryPower: 0.2) == .pending, "Recovery needs stable samples")
        check(flow.sample(batteryPower: -0.3) == .pending, "Small fluctuations are tolerated")
        check(flow.sample(batteryPower: 0) == .held, "Stable near-zero flow verifies hold")
        _ = flow.sample(batteryPower: 15)
        _ = flow.sample(batteryPower: 16)
        check(flow.sample(batteryPower: 14) == .charging, "Continuing to charge is not a successful hold")
        check(flow.sample(batteryPower: .nan) == .pending, "Invalid power readings reset verification")
        check(!ControlServiceRefreshPolicy.needsRefresh(previous: nil, current: "os:hash"),
              "First registration must not be torn down immediately")
        check(!ControlServiceRefreshPolicy.needsRefresh(previous: "os:hash", current: "os:hash"),
              "Same verified build does not require re-registration")
        check(ControlServiceRefreshPolicy.needsRefresh(previous: "os:old", current: "os:new"),
              "Changed helper requires migration")
        check(ControlServiceRefreshPolicy.needsRefresh(previous: "old:hash", current: "new:hash"),
              "Changed OS requires migration")
        for (index, level) in [79, 80, 81, 80, 79, 78, 79, 77, 78, 80].enumerated() {
            let state = normal.evaluate(percentage: level, limit: 80, sailing: false,
                                        sailingRange: 5, automaticDischarge: true, initialize: index == 0)
            check(state.adapter, "Normal charge overshoot must never force battery power")
            check(state.charging == [true, false, false, false, false, true, true, true, true, false][index],
                  "Hold must survive one/two point fluctuations")
        }
        var explicit = ChargeLimitPolicy()
        for (i, level) in [90, 85, 81, 80, 81, 79].enumerated() {
            let state = explicit.evaluate(percentage: level, limit: 80, sailing: false,
                                          sailingRange: 5, automaticDischarge: true, initialize: i == 0)
            check(state.adapter == (i >= 3), "Explicit automatic discharge stops once and stays stopped")
            check(!state.charging, "Automatic discharge must not charge")
        }
        var disabled = ChargeLimitPolicy()
        check(disabled.evaluate(percentage: 95, limit: 80, sailing: false, sailingRange: 5,
                                automaticDischarge: false, initialize: true).adapter,
              "Disabled auto-discharge always retains adapter power")
        var sailing = ChargeLimitPolicy()
        for (i, level) in [78, 76, 75, 74, 79, 80].enumerated() {
            let state = sailing.evaluate(percentage: level, limit: 80, sailing: true, sailingRange: 5,
                                         automaticDischarge: false, initialize: i == 0)
            check(state.adapter, "Sailing must not force discharge")
            check(state.charging == [false, false, false, true, true, false][i], "Sailing hysteresis")
        }
        for charge in [false, true] {
            for adapter in [false, true] {
                var sleep = ChargingPowerPolicy()
                sleep.managed = true
                sleep.charging = charge
                sleep.adapter = adapter
                sleep.stopWhileSleeping = true
                sleep.sleeping = true
                check(!sleep.effective.charging && sleep.effective.adapter,
                      "Sleep pauses charging and restores AC, even if unplugged before sleep")
                sleep.sleeping = false
                check(sleep.effective.charging == (charge && adapter) && sleep.effective.adapter == adapter,
                      "Fresh awake request restores policy")
            }
        }
        var noSleepOverride = ChargingPowerPolicy()
        noSleepOverride.managed = true
        noSleepOverride.charging = false
        noSleepOverride.sleeping = true
        check(!noSleepOverride.effective.charging, "Manual pause survives sleep with sleep option disabled")

        let adapterOnly = SimulatedBattery(capabilities: BatteryCapabilities(inhibitChargeControl: false, forceDischargeControl: true))
        if ProcessInfo.processInfo.operatingSystemVersion.majorVersion == 27 {
            check(adapterOnly.capabilities.nativeChargeControl && !adapterOnly.capabilities.adapterChargeControl,
                  "macOS 27 must never fall back to cutting AC")
        }
        var native = NativeChargePolicy()
        var nativeRequest = ChargingPowerPolicy()
        nativeRequest.managed = true
        nativeRequest.chargeCeiling = 70
        nativeRequest.rechargeBelow = 65
        for level in [50, 69, 70, 69, 68, 65, 64] {
            nativeRequest.charging = level < 70
            check(native.target(nativeRequest, displayed: level, connected: true) == 70,
                  "A normal target is constant across the old cycling band")
        }
        nativeRequest.chargeCeiling = 52
        check(native.target(nativeRequest, displayed: 70, connected: true) == 70, "Lowering the target must not drain the battery")
        check(native.target(nativeRequest, displayed: 69, connected: true) == 70, "Avoid chasing a small drop")
        check(native.target(nativeRequest, displayed: 52, connected: true) == 52, "Apply deferred target after a natural drop")
        nativeRequest.chargeCeiling = 77
        nativeRequest.adapterHold = true
        check(native.target(nativeRequest, displayed: 59, connected: true) == 59, "Manual hold captures macOS percentage")
        check(native.target(nativeRequest, displayed: 58, connected: true) == 59, "Hold does not chase falling capacity")
        nativeRequest.adapterHold = false
        nativeRequest.sleeping = true
        nativeRequest.stopWhileSleeping = true
        check(native.target(nativeRequest, displayed: 58, connected: true) == 58, "Sleep never cuts AC")
        nativeRequest.sleeping = false
        check(native.target(nativeRequest, displayed: 58, connected: true) == 77, "Wake restores the target")
        check(native.target(nativeRequest, displayed: 45, connected: false) == 77, "Unplugged drain cannot lower next charge target")
        nativeRequest.chargeCeiling = 100
        check(native.target(nativeRequest, displayed: 52, connected: true) == 100, "Top-up releases the ceiling")
        let registrations = try NativeLimitRegistration.targets("""
        Battery level limits:
        (
          { Terminated = 0; chargeSocLimitSoc = 70; chargeSocLimitReason = manualChargeLimit; chargeSocLimitOwner = 457; },
          { Terminated = 1; chargeSocLimitSoc = 80; chargeSocLimitReason = manualChargeLimit; },
          { Terminated = 0; chargeSocLimitSoc = 90; chargeSocLimitReason = other; }
        )
        """)
        check(registrations == [70], "Only live manual registrations verify the requested target")
        check((try? NativeLimitRegistration.targets("No battery level limits set")) == [], "Recognize an explicit release")
        check((try? NativeLimitRegistration.targets("Battery level limits: ({ Terminated = 0; })")) == nil,
              "Unrecognized output must not verify release")
        try adapterOnly.applyAdapterState(enabled: false)
        check(adapterOnly.writes == ["discharge=true"], "Adapter fallback must never touch denied charge registers")
        adapterOnly.writes = []
        try adapterOnly.applyAdapterState(enabled: false)
        check(adapterOnly.writes.isEmpty, "Stable adapter hold avoids repeated writes")
        try adapterOnly.applyAdapterState(enabled: true)
        check(!adapterOnly.discharging && adapterOnly.writes == ["discharge=false"], "Adapter restoration is independently verified")
        adapterOnly.ignoreWrites = true
        do {
            try adapterOnly.applyAdapterState(enabled: false)
            preconditionFailure("Ignored adapter writes must not report success")
        } catch SMCBatteryError.stateVerificationFailed { checks += 1 }
        let noControl = SimulatedBattery(capabilities: BatteryCapabilities(inhibitChargeControl: false, forceDischargeControl: false))
        do {
            try noControl.applyAdapterState(enabled: false)
            preconditionFailure("No adapter capability must fail")
        } catch SMCBatteryError.unsupportedCapability { checks += 1 }
        var adapterRequest = ChargingPowerPolicy()
        adapterRequest.managed = true
        for upper in 10...99 {
            for range in 1...20 {
                adapterRequest.chargeCeiling = upper
                adapterRequest.rechargeBelow = max(5, upper - range)
                let middle = Double(upper + adapterRequest.rechargeBelow) / 2
                check(!AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: Double(upper), currentlyEnabled: true),
                      "Every custom upper limit cuts adapter power")
                check(AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: Double(adapterRequest.rechargeBelow), currentlyEnabled: false),
                      "Every lower threshold restores adapter power")
                check(AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: middle, currentlyEnabled: true),
                      "Hysteresis does not cut early")
                check(!AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: middle, currentlyEnabled: false),
                      "Hysteresis does not reconnect early")
            }
        }
        adapterRequest.chargeCeiling = 73
        adapterRequest.rechargeBelow = 68
        adapterRequest.charging = false
        check(AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: 68, currentlyEnabled: false),
              "Fresh daemon telemetry resumes below threshold even if the GUI request is stale")
        adapterRequest.adapterHold = true
        check(!AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: 50, currentlyEnabled: true),
              "Manual/thermal hold overrides normal recharge threshold")
        check(AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: 5, currentlyEnabled: false),
              "Low reserve overrides a manual hold")
        adapterRequest.adapterHold = false
        adapterRequest.sleeping = true
        adapterRequest.stopWhileSleeping = true
        check(!AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: 60, currentlyEnabled: true),
              "Sleep pause cuts adapter power before acknowledging sleep")
        adapterRequest.sleeping = false
        check(AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: 60, currentlyEnabled: false),
              "Wake uses fresh lower threshold and reconnects")
        for invalid in [Double.nan, Double.infinity, -1, 101] {
            check(AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: invalid, currentlyEnabled: false),
                  "Invalid telemetry restores adapter power")
        }
        check(AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: nil, currentlyEnabled: false),
              "Missing telemetry restores adapter power")
        adapterRequest.managed = false
        check(AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: 80, currentlyEnabled: false),
              "Disabling management restores adapter power")
        adapterRequest.managed = true
        adapterRequest.chargeCeiling = 100
        check(AdapterChargePolicy.adapterEnabled(policy: adapterRequest, percentage: 100, currentlyEnabled: false),
              "A full-charge request leaves adapter enabled")
        let hardware = SimulatedBattery()
        hardware.discharging = true
        try hardware.applyPowerState(charging: false, adapter: true)
        check(hardware.writes == ["discharge=false", "inhibit=true"], "Restore adapter BEFORE pausing")
        hardware.writes = []
        try hardware.applyPowerState(charging: false, adapter: true)
        check(hardware.writes.isEmpty, "Stable state must avoid redundant SMC writes")
        try hardware.applyPowerState(charging: false, adapter: false)
        check(hardware.discharging && !hardware.inhibited, "Discharge honors coupled registers")
        hardware.writes = []
        try hardware.applyPowerState(charging: true, adapter: true)
        check(!hardware.discharging && !hardware.inhibited, "Resume leaves adapter connected")
        hardware.ignoreWrites = true
        do {
            try hardware.applyPowerState(charging: false, adapter: true)
            preconditionFailure("Readback must reject ignored firmware writes")
        } catch SMCBatteryError.stateVerificationFailed { checks += 1 }
        let holdRegisters = SimulatedFirmware()
        let holdController = FirmwareChargeLimitController(registers: holdRegisters)
        var aboveTargetHold = FirmwareHoldPolicy()
        let heldUpper = aboveTargetHold.upper(charging: false, ceiling: 60, percentage: 90)
        try holdController.set(lower: 50, upper: heldUpper)
        check(holdRegisters.state == FirmwareChargeLimitState(activation: 2, lower: 50, upper: 90),
              "Above-target hold keeps limit active at current capacity, never disables it or writes 60")
        holdRegisters.operations = []
        let repeatedUpper = aboveTargetHold.upper(charging: false, ceiling: 60, percentage: 89)
        try holdController.set(lower: 50, upper: repeatedUpper)
        check(holdRegisters.operations.isEmpty, "Declining capacity must not cause repeated threshold writes")
        let frozenLower = aboveTargetHold.lower(rechargeBelow: 50, upper: repeatedUpper)
        for target in [40, 23, 60] {
            let upper = aboveTargetHold.upper(charging: false, ceiling: target, percentage: 89)
            let lower = aboveTargetHold.lower(rechargeBelow: target - 10, upper: upper)
            try holdController.set(lower: lower, upper: upper)
            check(lower == frozenLower && holdRegisters.operations.isEmpty,
                  "Slider edits must produce zero firmware writes while paused")
        }
        let firmware = SimulatedFirmware()
        let firmwareControl = FirmwareChargeLimitController(registers: firmware)
        try firmwareControl.set(lower: 75, upper: 80)
        check(firmware.operations == ["active=0", "upper=80", "lower=75", "active=2"],
              "Firmware activation must follow the complete interval")
        firmware.operations = []
        try firmwareControl.set(lower: 75, upper: 80)
        check(firmware.operations.isEmpty, "Stable firmware interval requires no writes")
        let baseline = firmware.state
        firmware.failNextLowerWrite = true
        do {
            try firmwareControl.set(lower: 40, upper: 50)
            preconditionFailure("Partial firmware failure must propagate")
        } catch { checks += 1 }
        check(firmware.state == baseline, "Partial firmware write restores the original interval")
        try firmwareControl.set(lower: 0, upper: 1)
        check(firmware.state.upper == 1 && firmware.state.activation == 2,
              "Low-level codec supports the minimum interval; production policy must not use it to force a hold")
        try firmwareControl.replace(with: baseline)
        check(firmware.state == baseline, "Original system settings restore exactly")
        firmware.denyWrites = true
        do {
            try firmwareControl.set(lower: 20, upper: 30)
            preconditionFailure("Private entitlement denial must not report success")
        } catch SMCError.notPrivileged { checks += 1 }
        check(firmware.state == baseline, "Denied writes leave the original state intact")
        firmware.denyWrites = false
        firmware.state = FirmwareChargeLimitState(activation: 0, lower: 0, upper: 0)
        firmware.ignoreActivation = true
        do {
            try firmwareControl.set(lower: 50, upper: 60)
            preconditionFailure("Ignored firmware activation must fail readback")
        } catch SMCBatteryError.stateVerificationFailed { checks += 1 }
        check(firmware.state == FirmwareChargeLimitState(activation: 0, lower: 0, upper: 0),
              "Ignored activation restores the disabled state")
        for interval in [(-1, 80), (80, 80), (81, 80), (80, 101)] {
            do {
                try firmwareControl.set(lower: interval.0, upper: interval.1)
                preconditionFailure("Invalid firmware interval accepted")
            } catch SMCBatteryError.unsupportedCapability { checks += 1 }
        }
        let encoded = try UInt32(80).encode()
        check(withUnsafeBytes(of: encoded) { Array($0.prefix(4)) } == [80, 0, 0, 0],
              "Firmware percentage codec must be little endian")
        print("PASS: \(checks) charging, sleep, firmware, rollback and readback checks")
    }
}
