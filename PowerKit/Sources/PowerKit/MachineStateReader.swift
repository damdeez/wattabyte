import CoreGraphics
import Darwin
import Foundation
import IOKit.pwr_mgt

/// Reads the state of this Mac once, for when the app isn't running.
@MainActor
public enum MachineStateReader {
    /// Takes as long as `interval`, because CPU use is the difference between two readings.
    public static func read(over interval: TimeInterval = 1) -> MachineState {
        let load = LoadMonitor()
        let apps = AppUseMonitor()
        apps.refresh()
        Thread.sleep(forTimeInterval: interval)
        load.refresh()
        apps.refresh()

        var state = MachineState()
        state.memory = SystemMemoryReader().read()
        state.largestApp = apps.memoryUse.first
        state.cpuLoad = load.load.cpu
        state.busiestApp = apps.cpuUse.first
        state.heat = ProcessInfo.processInfo.thermalState
        state.freeDiskSpace = freeDiskSpace()
        state.battery = SystemPowerReader().read().battery
        state.isKeptAwake = isKeptAwake()
        state.isScreenLocked = isScreenLocked()
        return state
    }

    private static func freeDiskSpace() -> Int64? {
        // Counts what macOS can delete to make room, such as caches, like the Finder does.
        try? URL.homeDirectory
            .resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
            .volumeAvailableCapacityForImportantUsage
    }

    private static func isKeptAwake() -> Bool {
        var result: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&result) == kIOReturnSuccess,
            let assertions = result?.takeRetainedValue() as? [Int: [[String: Any]]]
        else {
            return false
        }
        return assertions.contains { processID, assertions in
            isOwnProcess(pid_t(processID)) && assertions.contains(where: Self.preventsSleep)
        }
    }

    nonisolated static func preventsSleep(_ assertion: [String: Any]) -> Bool {
        let types = [
            kIOPMAssertPreventUserIdleSystemSleep, kIOPMAssertPreventUserIdleDisplaySleep,
            kIOPMAssertionTypePreventSystemSleep, kIOPMAssertionTypeNoIdleSleep, kIOPMAssertionTypeNoDisplaySleep,
        ]
        let type = assertion[kIOPMAssertionTypeKey] as? String
        let level = assertion[kIOPMAssertionLevelKey] as? Int
        return type.map(types.contains) == true && level != Int(kIOPMAssertionLevelOff)
    }

    /// The system itself keeps the Mac awake while the display is on, which says nothing about later.
    private static func isOwnProcess(_ processID: pid_t) -> Bool {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        return proc_pidinfo(processID, PROC_PIDTBSDINFO, 0, &info, size) == size && info.pbi_uid == getuid()
    }

    private static func isScreenLocked() -> Bool {
        // The key is only there while the screen is locked. Apple doesn't document it.
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        return session?["CGSSessionScreenIsLocked"] as? Bool ?? false
    }
}
