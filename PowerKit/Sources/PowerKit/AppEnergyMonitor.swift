import Foundation
import Observation

/// Keeps track of which apps are using significant energy.
@MainActor
@Observable
public final class AppEnergyMonitor {
    private static let interval: Duration = .seconds(5)

    /// The apps using the most energy, highest first.
    public private(set) var significantUse: [AppEnergyUse] = []

    @ObservationIgnored private let reader: any ProcessEnergyReading
    @ObservationIgnored private var tracker = AppEnergyTracker()
    @ObservationIgnored private var updates: Task<Void, Never>?

    public init(reader: any ProcessEnergyReading = SystemProcessEnergyReader()) {
        self.reader = reader
    }

    /// Starts taking readings. This runs all the time, so the average is ready when it's needed.
    public func start() {
        updates?.cancel()
        updates = Task { [weak self] in
            while !Task.isCancelled {
                self?.refresh(at: .now)
                try? await Task.sleep(for: Self.interval, tolerance: Self.interval / 5)
            }
        }
    }

    func refresh(at date: Date) {
        tracker.record(reader.read(), at: date)
        if tracker.significantUse != significantUse {
            significantUse = tracker.significantUse
        }
    }
}
