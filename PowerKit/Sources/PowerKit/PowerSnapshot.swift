import Foundation

/// Where the Mac is currently getting its power from.
public enum PowerSource: Sendable, Hashable {
    case charger
    case battery
}

/// Everything known about the Mac's power at one moment.
public struct PowerSnapshot: Equatable, Sendable {
    public var date: Date
    public var source: PowerSource
    /// The power arriving from the charger, in watts.
    public var inputWatts: Double?
    /// The power the Mac itself is using, in watts.
    public var systemWatts: Double?
    public var battery: Battery?
    public var charger: Charger?

    public init(
        date: Date,
        source: PowerSource,
        inputWatts: Double? = nil,
        systemWatts: Double? = nil,
        battery: Battery? = nil,
        charger: Charger? = nil
    ) {
        self.date = date
        self.source = source
        self.inputWatts = inputWatts
        self.systemWatts = systemWatts
        self.battery = battery
        self.charger = charger
    }

    /// The reading to lead with: what the charger delivers, or what the Mac draws on battery.
    public var headlineWatts: Double? {
        switch source {
        case .charger:
            inputWatts
        case .battery:
            systemWatts
        }
    }
}

public struct Battery: Equatable, Sendable {
    public enum State: Sendable {
        case charging
        case full
        /// Plugged in but holding its charge, for example because of a charge limit.
        case notCharging
        case discharging
    }

    /// The charge level, from 0 to 100.
    public var level: Int
    public var state: State
    /// The time until empty or full, or `nil` while macOS is still estimating.
    public var timeRemaining: Duration?
    /// The power flowing into (positive) or out of (negative) the battery, in watts.
    public var watts: Double?
    /// The maximum capacity relative to when the battery was new, from 0 to 100.
    public var health: Int?
    public var cycleCount: Int?
    /// The temperature in degrees Celsius.
    public var temperature: Double?

    public init(
        level: Int,
        state: State,
        timeRemaining: Duration? = nil,
        watts: Double? = nil,
        health: Int? = nil,
        cycleCount: Int? = nil,
        temperature: Double? = nil
    ) {
        self.level = level
        self.state = state
        self.timeRemaining = timeRemaining
        self.watts = watts
        self.health = health
        self.cycleCount = cycleCount
        self.temperature = temperature
    }
}

/// The connected charger, described with the fields System Information shows.
///
/// Chargers differ in what they report, so any field can be missing.
public struct Charger: Equatable, Sendable {
    /// The maximum power the charger negotiated, in watts.
    public var ratedWatts: Int?
    public var volts: Double?
    public var amps: Double?
    public var name: String?
    public var manufacturer: String?
    public var model: String?
    public var serialNumber: String?
    public var hardwareVersion: String?
    public var firmwareVersion: String?
    public var id: Int?
    public var family: UInt32?
    public var isWireless: Bool

    public init(
        ratedWatts: Int? = nil,
        volts: Double? = nil,
        amps: Double? = nil,
        name: String? = nil,
        manufacturer: String? = nil,
        model: String? = nil,
        serialNumber: String? = nil,
        hardwareVersion: String? = nil,
        firmwareVersion: String? = nil,
        id: Int? = nil,
        family: UInt32? = nil,
        isWireless: Bool = false
    ) {
        self.ratedWatts = ratedWatts
        self.volts = volts
        self.amps = amps
        self.name = name
        self.manufacturer = manufacturer
        self.model = model
        self.serialNumber = serialNumber
        self.hardwareVersion = hardwareVersion
        self.firmwareVersion = firmwareVersion
        self.id = id
        self.family = family
        self.isWireless = isWireless
    }
}
