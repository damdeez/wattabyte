import Foundation

/// An app's average power use, including all its helper processes.
public struct AppEnergyUse: Identifiable, Equatable, Sendable {
    public let app: RunningApp
    public let watts: Double

    public var id: pid_t {
        app.processID
    }

    public init(app: RunningApp, watts: Double) {
        self.app = app
        self.watts = watts
    }
}

/// Turns the energy counters of processes into the average power of apps.
struct AppEnergyTracker {
    private struct Interval {
        let end: Date
        let duration: TimeInterval
        let joules: [RunningApp: Double]
    }

    /// The average power at which an app starts to count as significant.
    static let significantWatts = 1.0
    /// Once listed, an app stays until it drops below this, so it doesn't flicker in and out.
    static let insignificantWatts = 0.7
    /// Readings further apart than this span a sleep, which would distort the average.
    static let longestInterval: TimeInterval = 30

    let window: TimeInterval
    private(set) var significantUse: [AppEnergyUse] = []

    private var counters: [ProcessUse.ID: Double] = [:]
    private var lastReading: Date?
    private var intervals: [Interval] = []

    init(window: TimeInterval = 60) {
        self.window = window
    }

    mutating func record(_ processes: [ProcessUse], at date: Date) {
        defer {
            counters = Dictionary(processes.map { ($0.id, $0.joules) }) { $1 }
            lastReading = date
        }

        guard let lastReading else {
            return
        }
        let duration = date.timeIntervalSince(lastReading)
        guard duration > 0, duration <= Self.longestInterval else {
            intervals = []
            return
        }

        var joules: [RunningApp: Double] = [:]
        for process in processes {
            // A process without a counter started since the last reading, so all its energy is new.
            joules[process.app, default: 0] += max(0, process.joules - (counters[process.id] ?? 0))
        }
        intervals.append(Interval(end: date, duration: duration, joules: joules))
        intervals.removeAll { [window] in date.timeIntervalSince($0.end) >= window }

        updateSignificantUse(runningApps: Set(processes.map(\.app)))
    }

    private mutating func updateSignificantUse(runningApps: Set<RunningApp>) {
        let duration = intervals.reduce(0) { $0 + $1.duration }
        let totals = intervals.reduce(into: [RunningApp: Double]()) { totals, interval in
            totals.merge(interval.joules, uniquingKeysWith: +)
        }
        let listed = Set(significantUse.map(\.app))

        significantUse =
            totals
            .filter { runningApps.contains($0.key) }
            .map { AppEnergyUse(app: $0.key, watts: $0.value / duration) }
            .filter { $0.watts >= (listed.contains($0.app) ? Self.insignificantWatts : Self.significantWatts) }
            .sorted { $0.watts > $1.watts }
    }
}
