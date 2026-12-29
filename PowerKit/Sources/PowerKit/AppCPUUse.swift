import Foundation

/// The share of the Mac's CPU an app uses, including all its helper processes.
public struct AppCPUUse: Equatable, Sendable {
    public let app: RunningApp
    /// From 0 to 1, where 1 means every core is busy. Activity Monitor counts per core instead.
    public let share: Double

    public init(app: RunningApp, share: Double) {
        self.app = app
        self.share = share
    }
}

/// Turns the CPU time of processes into the share each app used since the reading before.
struct AppCPUTracker {
    let coreCount: Int
    /// The apps that used the CPU, highest first.
    private(set) var use: [AppCPUUse] = []

    private var counters: [ProcessUse.ID: Double] = [:]
    private var lastReading: Date?

    init(coreCount: Int = ProcessInfo.processInfo.activeProcessorCount) {
        self.coreCount = coreCount
    }

    mutating func record(_ processes: [ProcessUse], at date: Date) {
        defer {
            counters = Dictionary(processes.map { ($0.id, $0.cpuSeconds) }) { $1 }
            lastReading = date
        }

        // Readings far apart span a sleep, which would distort the average.
        guard let duration = lastReading.map(date.timeIntervalSince), duration > 0,
            duration <= AppEnergyTracker.longestInterval
        else {
            use = []
            return
        }

        use =
            processes
            .reduce(into: [RunningApp: Double]()) { seconds, process in
                // A process without a counter started since the last reading, so all its time is new.
                seconds[process.app, default: 0] += max(0, process.cpuSeconds - (counters[process.id] ?? 0))
            }
            .filter { $0.value > 0 }
            .map { AppCPUUse(app: $0.key, share: $0.value / duration / Double(coreCount)) }
            .sorted { $0.share > $1.share }
    }
}
