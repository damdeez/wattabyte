import AppKit
import CPowerKit
import Darwin

/// Something that can read how much energy, CPU time and memory the processes of running apps use.
@MainActor
public protocol ProcessUseReading {
    func read() -> [ProcessUse]
}

/// Reads the energy, CPU and memory counters macOS keeps for every process.
///
/// Only the user's own processes can be read, which covers their apps but not system services.
@MainActor
public final class SystemProcessUseReader: ProcessUseReading {
    /// The app each known process belongs to, or `nil` if it doesn't belong to one.
    private var apps: [ProcessUse.ID: RunningApp?] = [:]

    /// CPU time is counted in ticks of the Mac's clock, which aren't nanoseconds on Apple silicon.
    private let secondsPerTick: Double = {
        var timebase = mach_timebase_info()
        mach_timebase_info(&timebase)
        return Double(timebase.numer) / Double(timebase.denom) / 1_000_000_000
    }()

    public init() {}

    public func read() -> [ProcessUse] {
        var knownApps: [ProcessUse.ID: RunningApp?] = [:]
        let processes = allProcessIDs().compactMap { processID -> ProcessUse? in
            guard let usage = resourceUsage(of: processID) else {
                return nil
            }
            let id = ProcessUse.ID(processID: processID, startTime: usage.ri_proc_start_abstime)
            let app = apps[id] ?? app(for: processID)
            knownApps[id] = .some(app)

            return app.map {
                ProcessUse(
                    id: id,
                    app: $0,
                    joules: Double(usage.ri_energy_nj) / 1_000_000_000,
                    cpuSeconds: Double(usage.ri_user_time + usage.ri_system_time) * secondsPerTick,
                    memory: usage.ri_phys_footprint
                )
            }
        }
        apps = knownApps
        return processes
    }

    private func allProcessIDs() -> [pid_t] {
        // Leave room for processes that start between the two calls.
        var processIDs = [pid_t](repeating: 0, count: Int(proc_listallpids(nil, 0)) + 64)
        let count = proc_listallpids(&processIDs, Int32(processIDs.count * MemoryLayout<pid_t>.stride))
        return Array(processIDs.prefix(max(0, Int(count))))
    }

    private func resourceUsage(of processID: pid_t) -> rusage_info_v6? {
        var usage = rusage_info_v6()
        let status = withUnsafeMutablePointer(to: &usage) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(processID, RUSAGE_INFO_V6, $0)
            }
        }
        return status == 0 ? usage : nil
    }

    /// The app a process belongs to.
    ///
    /// Command line tools can be responsible for themselves, even when an app started them. Coding agents do
    /// this, so without looking at what started them, none of their work would count towards an app.
    private func app(for processID: pid_t) -> RunningApp? {
        Self.nearestApp(to: processID, app: app(responsibleFor:), parent: parent(of:))
    }

    /// The app of a process, or else of the closest process above it that has one.
    nonisolated static func nearestApp(
        to processID: pid_t,
        app: (pid_t) -> RunningApp?,
        parent: (pid_t) -> pid_t?
    ) -> RunningApp? {
        var current: pid_t? = processID
        // Process 1 starts everything, so it says nothing about where a process belongs.
        while let processID = current, processID > 1 {
            if let app = app(processID) {
                return app
            }
            current = parent(processID)
        }
        return nil
    }

    private func parent(of processID: pid_t) -> pid_t? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(processID, PROC_PIDTBSDINFO, 0, &info, size) == size else {
            return nil
        }
        return pid_t(info.pbi_ppid)
    }

    private func app(responsibleFor processID: pid_t) -> RunningApp? {
        let responsibleID = responsibility_get_pid_responsible_for_pid(processID)
        guard
            let app = NSRunningApplication(processIdentifier: responsibleID > 0 ? responsibleID : processID),
            let name = app.localizedName
        else {
            return nil
        }
        return RunningApp(processID: app.processIdentifier, name: name)
    }
}
