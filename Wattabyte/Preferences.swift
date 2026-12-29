import Foundation
import Observation
import PowerKit

/// The user's choices, saved between launches.
@Observable
final class Preferences {
    private static let displayModeKey = "displayMode"

    var displayMode: DisplayMode {
        didSet {
            defaults.set(displayMode.rawValue, forKey: Self.displayModeKey)
        }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        displayMode = defaults.string(forKey: Self.displayModeKey).flatMap(DisplayMode.init) ?? .power
    }
}
