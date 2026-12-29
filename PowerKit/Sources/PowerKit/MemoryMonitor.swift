import Foundation
import Observation

/// Keeps an up-to-date reading of the Mac's memory use.
@MainActor
@Observable
public final class MemoryMonitor {
    private static let interval: Duration = .seconds(2)

    /// The latest reading, or `nil` if macOS didn't report one.
    public private(set) var use: MemoryUse?

    @ObservationIgnored private let reader: any MemoryReading
    @ObservationIgnored private var updates: Task<Void, Never>?

    public init(reader: any MemoryReading = SystemMemoryReader()) {
        self.reader = reader
        use = reader.read()
    }

    /// Starts taking readings.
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
    public func refresh() {
        use = reader.read()
    }
}
