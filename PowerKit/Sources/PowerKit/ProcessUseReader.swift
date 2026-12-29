import AppKit
import CPowerKit
import Darwin

/// Something that can read how much energy and memory the processes of running apps use.
@MainActor
public protocol ProcessUseReading {
    func read() -> [ProcessUse]
}

/// Reads the energy and memory counters macOS keeps for every process.
///
/// Only the user's own processes can be read, which covers their apps but not system services.
@MainActor
public final class SystemProcessUseReader: ProcessUseReading {
    /// The app each known process belongs to, or `nil` if it doesn't belong to one.
    private var apps: [ProcessUse.ID: RunningApp?] = [:]

    public init() {}

    public func read() -> [ProcessUse] {
        var knownApps: [ProcessUse.ID: RunningApp?] = [:]
        let processes = allProcessIDs().compactMap { processID -> ProcessUse? in
            guard let usage = resourceUsage(of: processID) else {
                return nil
            }
            let id = ProcessUse.ID(processID: processID, startTime: usage.ri_proc_start_abstime)
            let app = apps[id] ?? app(responsibleFor: processID)
            knownApps[id] = .some(app)

            return app.map {
                ProcessUse(
                    id: id, app: $0, joules: Double(usage.ri_energy_nj) / 1_000_000_000, memory: usage.ri_phys_footprint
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
