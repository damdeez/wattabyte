import Foundation

/// What the menu bar item shows.
public enum DisplayMode: String, CaseIterable, Sendable {
    case battery
    case power
    /// Watts above memory in use, in small text.
    case compact

    public var next: DisplayMode {
        switch self {
        case .battery:
            .power
        case .power:
            .compact
        case .compact:
            .battery
        }
    }
}

/// The icons and text of the menu bar item for a given reading.
public struct StatusItemContent: Equatable, Sendable {
    /// An icon and the text next to it.
    public struct Line: Equatable, Sendable {
        public let symbolName: String
        public let text: String
    }

    /// One line, or two to show above each other.
    public let lines: [Line]
    public let accessibilityLabel: String

    /// - Parameter memory: The memory in use, which only the compact mode shows.
    public init(snapshot: PowerSnapshot, memory: @autoclosure () -> MemoryUse?, mode: DisplayMode) {
        switch mode {
        case .battery:
            let level = snapshot.battery?.level.formatted(.percent) ?? "–"
            lines = [Line(symbolName: snapshot.battery?.symbolName ?? "battery.0percent", text: level)]
            accessibilityLabel = "Battery \(level)"
        case .power:
            lines = [Line(power: snapshot)]
            accessibilityLabel = Self.powerDescription(snapshot)
        case .compact:
            let memory = memory()
            lines = [Line(power: snapshot), Line(memory: memory)]
            accessibilityLabel = "\(Self.powerDescription(snapshot)), \(Self.memoryDescription(memory))"
        }
    }

    private static func powerDescription(_ snapshot: PowerSnapshot) -> String {
        let watts = snapshot.headlineWatts?.formattedAsWatts() ?? "–"
        return switch snapshot.source {
        case .charger:
            "Receiving \(watts) from charger"
        case .battery:
            "Using \(watts) from battery"
        }
    }

    private static func memoryDescription(_ memory: MemoryUse?) -> String {
        let description = "\(memory?.used.formattedAsMemory() ?? "–") of memory in use"
        return memory?.isUnderPressure == true ? "\(description), memory pressure is high" : description
    }
}

extension StatusItemContent.Line {
    fileprivate init(power snapshot: PowerSnapshot) {
        let watts = snapshot.headlineWatts
        symbolName = snapshot.source == .charger ? "bolt.fill" : "bolt"
        text = Self.reservingTwoDigits(watts?.formattedAsWatts() ?? "–", for: watts, fractionDigits: 0)
    }

    fileprivate init(memory: MemoryUse?) {
        symbolName = memory?.isUnderPressure == true ? "memorychip.fill" : "memorychip"
        text = Self.reservingTwoDigits(
            memory?.used.formattedAsMemory() ?? "–",
            for: memory?.used.gigabytesOfMemory,
            fractionDigits: 1
        )
    }

    /// Fills the place of a missing tens digit, so the menu bar doesn't shift between 9 and 10 W.
    private static func reservingTwoDigits(_ text: String, for value: Double?, fractionDigits: Int) -> String {
        let figureSpace = "\u{2007}"
        let scale = pow(10, Double(fractionDigits))
        return ((value ?? 0) * scale).rounded() < 10 * scale ? figureSpace + text : text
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
