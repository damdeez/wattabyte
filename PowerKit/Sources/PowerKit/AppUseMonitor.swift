import Foundation
import Observation

/// Keeps track of which apps are using significant energy, and how much CPU and memory each app uses.
@MainActor
@Observable
public final class AppUseMonitor {
    private static let interval: Duration = .seconds(5)

    /// The apps using the most energy, highest first.
    public private(set) var significantEnergyUse: [AppEnergyUse] = []
    /// The apps that used the CPU since the reading before, highest first.
    public private(set) var cpuUse: [AppCPUUse] = []
    /// The memory use of all running apps, highest first.
    public private(set) var memoryUse: [AppMemoryUse] = []

    @ObservationIgnored private let reader: any ProcessUseReading
    @ObservationIgnored private var energyTracker = AppEnergyTracker()
    @ObservationIgnored private var cpuTracker = AppCPUTracker()
    @ObservationIgnored private var updates: Task<Void, Never>?

    public init(reader: any ProcessUseReading = SystemProcessUseReader()) {
        self.reader = reader
    }

    /// Starts taking readings. This runs all the time, so the average energy use is ready when it's needed.
    public func start() {
        updates?.cancel()
        updates = Task { [weak self] in
            while !Task.isCancelled {
                self?.refresh()
                try? await Task.sleep(for: Self.interval, tolerance: Self.interval / 5)
            }
        }
    }

    /// Takes a reading right away.
    public func refresh(at date: Date = .now) {
        let processes = reader.read()
        energyTracker.record(processes, at: date)
        if energyTracker.significantUse != significantEnergyUse {
            significantEnergyUse = energyTracker.significantUse
        }
        cpuTracker.record(processes, at: date)
        cpuUse = cpuTracker.use
        memoryUse = AppMemoryUse.perApp(processes)
    }
}
