import Foundation
import Observation

/// Keeps an up-to-date reading of how busy the Mac's processors are.
@MainActor
@Observable
public final class LoadMonitor {
    private static let interval: Duration = .seconds(2)

    /// The latest reading. The CPU's part is the average since the reading before it, so the first one has none.
    public private(set) var load = SystemLoad()

    @ObservationIgnored private let reader: any LoadReading
    @ObservationIgnored private var ticks: CPUTicks?
    @ObservationIgnored private var updates: Task<Void, Never>?

    public init(reader: any LoadReading = SystemLoadReader()) {
        self.reader = reader
        refresh()
    }

    /// Starts taking readings.
    public func start() {
        updates?.cancel()
        updates = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.interval, tolerance: Self.interval / 5)
                self?.refresh()
            }
        }
    }

    /// Takes a reading right away.
    public func refresh() {
        let latest = reader.cpuTicks()
        let cpu = ticks.flatMap { latest?.load(since: $0) }
        ticks = latest
        load = SystemLoad(cpu: cpu, gpu: reader.gpuLoad())
    }
}
