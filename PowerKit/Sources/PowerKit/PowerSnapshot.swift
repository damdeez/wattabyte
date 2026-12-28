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
    /// The voltage and current behind `inputWatts`.
    public var inputLevel: ElectricalLevel?
    /// The power the Mac itself is using, in watts.
    public var systemWatts: Double?
    public var battery: Battery?
    public var charger: Charger?

    public init(
        date: Date,
        source: PowerSource,
        inputWatts: Double? = nil,
        inputLevel: ElectricalLevel? = nil,
        systemWatts: Double? = nil,
        battery: Battery? = nil,
        charger: Charger? = nil
    ) {
        self.date = date
        self.source = source
        self.inputWatts = inputWatts
        self.inputLevel = inputLevel
        self.systemWatts = systemWatts
        self.battery = battery
        self.charger = charger
    }

    /// The share of the charger's maximum power in use, from 0 to 1.
    public var chargerUse: Double? {
        guard let inputWatts, let ratedWatts = charger?.ratedWatts, ratedWatts > 0 else {
            return nil
        }
        return max(0, inputWatts) / Double(ratedWatts)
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

/// The Mac's internal battery.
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
