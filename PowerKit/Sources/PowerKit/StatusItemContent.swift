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
            let watts = snapshot.headlineWatts?.formattedAsWatts() ?? "–"
            title = Self.reservingTwoDigits(watts, for: snapshot.headlineWatts)
            switch snapshot.source {
            case .charger:
                symbolName = "bolt.fill"
                accessibilityLabel = "Receiving \(watts) from charger"
            case .battery:
                symbolName = "bolt"
                accessibilityLabel = "Using \(watts) from battery"
            }
        }
    }

    /// Fills the place of a missing tens digit, so the menu bar doesn't shift between 9 and 10 W.
    private static func reservingTwoDigits(_ text: String, for watts: Double?) -> String {
        let figureSpace = "\u{2007}"
        return (watts ?? 0).rounded() < 10 ? figureSpace + text : text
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
