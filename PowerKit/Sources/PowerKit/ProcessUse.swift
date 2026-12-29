import Darwin

/// An app that is running, identified by its main process.
public struct RunningApp: Hashable, Sendable {
    public let processID: pid_t
    public let name: String

    public init(processID: pid_t, name: String) {
        self.processID = processID
        self.name = name
    }
}

/// The energy and CPU time one process has used since it started, and the memory it uses now.
public struct ProcessUse: Sendable {
    /// Process IDs get reused, so the start time is needed to tell processes apart.
    public struct ID: Hashable, Sendable {
        let processID: pid_t
        let startTime: UInt64

        public init(processID: pid_t, startTime: UInt64) {
            self.processID = processID
            self.startTime = startTime
        }
    }

    let id: ID
    let app: RunningApp
    let joules: Double
    /// Adds up over cores, so it can grow faster than the clock.
    let cpuSeconds: Double
    /// The memory in bytes, counted the way Activity Monitor does.
    let memory: UInt64

    public init(id: ID, app: RunningApp, joules: Double, cpuSeconds: Double, memory: UInt64) {
        self.id = id
        self.app = app
        self.joules = joules
        self.cpuSeconds = cpuSeconds
        self.memory = memory
    }
}
