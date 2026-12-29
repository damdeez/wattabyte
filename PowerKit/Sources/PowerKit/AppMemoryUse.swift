import Darwin

/// The memory an app uses, including all its helper processes.
public struct AppMemoryUse: Identifiable, Equatable, Sendable {
    public let app: RunningApp
    /// The memory in bytes.
    public let used: UInt64

    public var id: pid_t {
        app.processID
    }

    public init(app: RunningApp, used: UInt64) {
        self.app = app
        self.used = used
    }

    /// Adds up the memory of each app's processes, highest first.
    static func perApp(_ processes: [ProcessUse]) -> [AppMemoryUse] {
        processes
            .reduce(into: [RunningApp: UInt64]()) { $0[$1.app, default: 0] += $1.memory }
            .map { AppMemoryUse(app: $0.key, used: $0.value) }
            // Apps using the same amount need a fixed order, or they'd swap places at random.
            .sorted { ($0.used, $1.id) > ($1.used, $0.id) }
    }
}
