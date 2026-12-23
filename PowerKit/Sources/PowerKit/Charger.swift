import Foundation

/// A voltage and the current at that voltage.
public struct ElectricalLevel: Hashable, Sendable {
    public var volts: Double
    public var amps: Double

    public init(volts: Double, amps: Double) {
        self.volts = volts
        self.amps = amps
    }

    public var watts: Double {
        volts * amps
    }
}

/// The port a charger is connected to.
public struct ChargerPort: Hashable, Sendable {
    /// The kind of port, such as "USB-C" or "MagSafe 3".
    public var kind: String
    public var number: Int

    public init(kind: String, number: Int) {
        self.kind = kind
        self.number = number
    }
}

/// What the chip in a USB-C cable says about it. Basic cables don't have one.
public struct Cable: Hashable, Sendable {
    public var manufacturer: String?
    /// The most power the cable can carry, in watts.
    public var maximumWatts: Int?
    /// The highest data rate, in gigabits per second.
    public var gigabitsPerSecond: Double?

    public init(manufacturer: String? = nil, maximumWatts: Int? = nil, gigabitsPerSecond: Double? = nil) {
        self.manufacturer = manufacturer
        self.maximumWatts = maximumWatts
        self.gigabitsPerSecond = gigabitsPerSecond
    }
}

/// The connected charger: the fields System Information shows, plus what the port negotiated.
///
/// Chargers differ in what they report, so any field can be missing.
public struct Charger: Equatable, Sendable {
    /// The maximum power the charger negotiated, in watts.
    public var ratedWatts: Int?
    /// The voltage and current behind `ratedWatts`.
    public var ratedLevel: ElectricalLevel?
    public var name: String?
    public var manufacturer: String?
    public var model: String?
    public var serialNumber: String?
    public var hardwareVersion: String?
    public var firmwareVersion: String?
    public var id: Int?
    public var family: UInt32?
    public var isWireless: Bool
    /// The port the charger is connected to, such as "USB-C" number 3.
    public var port: ChargerPort?
    /// The voltage and current combinations the charger offers, lowest voltage first.
    public var profiles: [ElectricalLevel] = []
    public var cable: Cable?

    public init(
        ratedWatts: Int? = nil,
        ratedLevel: ElectricalLevel? = nil,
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
        self.ratedLevel = ratedLevel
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
