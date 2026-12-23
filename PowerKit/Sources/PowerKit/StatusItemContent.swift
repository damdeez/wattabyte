import Foundation

/// What the menu bar item shows.
public enum DisplayMode: String, CaseIterable, Sendable {
    case battery
    case power

    public var next: DisplayMode {
        switch self {
        case .battery:
            .power
        case .power:
            .battery
        }
    }
}

/// The icon and text of the menu bar item for a given reading.
public struct StatusItemContent: Equatable, Sendable {
    public let symbolName: String
    public let title: String
    public let accessibilityLabel: String

    public init(snapshot: PowerSnapshot, mode: DisplayMode) {
        switch mode {
        case .battery:
            symbolName = snapshot.battery?.symbolName ?? "battery.0percent"
            title = snapshot.battery?.level.formatted(.percent) ?? "–"
            accessibilityLabel = "Battery \(title)"
        case .power:
            let watts = snapshot.headlineWatts
            switch snapshot.source {
            case .charger:
                symbolName = "bolt.fill"
                title = watts?.formattedAsWatts() ?? "–"
                accessibilityLabel = "Receiving \(title) from charger"
            case .battery:
                symbolName = snapshot.battery?.symbolName ?? "battery.0percent"
                title = watts.map { (-$0).formattedAsWatts() } ?? "–"
                accessibilityLabel = "Using \(watts?.formattedAsWatts() ?? "–") from battery"
            }
        }
    }
}

extension Battery {
    /// The SF Symbol that matches the charge level and state.
    public var symbolName: String {
        if state != .discharging {
            return "battery.100percent.bolt"
        }
        switch level {
        case 88...:
            return "battery.100percent"
        case 63..<88:
            return "battery.75percent"
        case 38..<63:
            return "battery.50percent"
        case 13..<38:
            return "battery.25percent"
        default:
            return "battery.0percent"
        }
    }
}

extension Double {
    /// Formats a number of watts for the current locale, such as "27 W".
    public func formattedAsWatts(fractionDigits: Int = 0, locale: Locale = .autoupdatingCurrent) -> String {
        // Adding zero turns "-0" into "0" after rounding.
        let scale = pow(10, Double(fractionDigits))
        let rounded = (self * scale).rounded() / scale + 0
        return Measurement(value: rounded, unit: UnitPower.watts).formatted(
            .measurement(
                width: .abbreviated,
                usage: .asProvided,
                numberFormatStyle: .number.precision(.fractionLength(fractionDigits))
            )
            .locale(locale)
        )
    }
}
