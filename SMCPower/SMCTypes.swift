import Foundation

/// macOS 27.2 moved raw capacities into BatteryData. Keep both layouts usable
/// without manufacturing a zero reading when a property is absent.
public enum BatteryRegistryValues {
    public static func nestedTemperatureCelsius(_ data: [String: Any]) -> Double? {
        guard let raw = (data["Temperature"] as? NSNumber)?.doubleValue else { return nil }
        let value = raw / 100
        return value.isFinite && (0...80).contains(value) ? value : nil
    }
    public static func physicalAdapterConnected(raw: Data) -> Bool? {
        guard raw.count == 1 else { return nil }
        // AC-W is si8: positive port identifiers mean present, -1 means absent.
        return Int8(bitPattern: raw[0]) > 0
    }
    public static func number(_ key: String, in properties: [String: Any]) -> Double? {
        let nested = properties["BatteryData"] as? [String: Any]
        return ((properties[key] ?? nested?[key]) as? NSNumber)?.doubleValue
    }
    public static func rawPercentage(in properties: [String: Any]) -> Double? {
        guard let current = number("AppleRawCurrentCapacity", in: properties),
              let full = number("AppleRawMaxCapacity", in: properties),
              current.isFinite, full.isFinite, current >= 0, full > 0 else { return nil }
        return min(100, current / full * 100)
    }
}

public struct SMCBatteryReading: Sendable {
    public let batteryVoltage: Double
    public let batteryCurrent: Double
    public let batteryPower: Double

    public init(
        batteryVoltage: Double,
        batteryCurrent: Double,
        batteryPower: Double
    ) {
        self.batteryVoltage = batteryVoltage
        self.batteryCurrent = batteryCurrent
        self.batteryPower = batteryPower
    }
}

public struct SMCAdapterReading: Sendable {
    public let adapterVoltage: Double
    public let adapterCurrent: Double
    public let adapterPower: Double

    public init(
        adapterVoltage: Double,
        adapterCurrent: Double,
        adapterPower: Double
    ) {
        self.adapterVoltage = adapterVoltage
        self.adapterCurrent = adapterCurrent
        self.adapterPower = adapterPower
    }
}

public struct DeviceCapabilities: Sendable {
    public let chargingControl: Bool
    public let adapterChargeControl: Bool
    public let nativeChargeControl: Bool
    public let adapterControl: Bool
    public let hasMagSafe: Bool
    public let magsafeLEDControl: Bool

    public init(
        chargingControl: Bool,
        adapterControl: Bool,
        hasMagSafe: Bool,
        magsafeLEDControl: Bool,
        adapterChargeControl: Bool = false,
        nativeChargeControl: Bool = false
    ) {
        self.chargingControl = chargingControl
        self.adapterChargeControl = adapterChargeControl
        self.nativeChargeControl = nativeChargeControl
        self.adapterControl = adapterControl
        self.hasMagSafe = hasMagSafe
        self.magsafeLEDControl = magsafeLEDControl
    }

    public static func from(
        battery: BatteryCapabilities,
        adapter: AdapterCapabilities
    ) -> DeviceCapabilities {
        DeviceCapabilities(
            chargingControl: battery.inhibitChargeControl || battery.adapterChargeControl || battery.nativeChargeControl,
            adapterControl: battery.forceDischargeControl,
            hasMagSafe: adapter.magSafeControl,
            magsafeLEDControl: adapter.magSafeControl,
            adapterChargeControl: battery.adapterChargeControl,
            nativeChargeControl: battery.nativeChargeControl
        )
    }
}
