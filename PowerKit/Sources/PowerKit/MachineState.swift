import Foundation

/// What matters to someone about to start heavy or long work on this Mac, such as a coding agent.
public struct MachineState: Sendable {
    public var memory: MemoryUse?
    public var largestApp: AppMemoryUse?
    public var cpuLoad: Double?
    public var busiestApp: AppCPUUse?
    public var heat = ProcessInfo.ThermalState.nominal
    /// The disk space macOS can make available, in bytes.
    public var freeDiskSpace: Int64?
    public var battery: Battery?
    /// Whether one of the user's apps or tools keeps the Mac from sleeping.
    public var isKeptAwake = false
    public var isScreenLocked = false

    public init() {}
}

extension MachineState {
    /// The CPU load from which other work clearly slows down.
    static let highCPULoad = 0.8
    /// The disk space below which a large build or download may not fit, in bytes.
    static let lowDiskSpace: Int64 = 10_000_000_000
    /// The battery level at which macOS warns about it too.
    static let lowBatteryLevel = 20

    /// What stands in the way of heavy or long work and what to do about it, or nothing when all is well.
    ///
    /// These are read by people and by agents, so each one is a sentence that makes sense by itself.
    public var warnings: [String] {
        [memoryWarning, cpuWarning, heatWarning, diskWarning, batteryWarning, sleepWarning, lockWarning]
            .compactMap(\.self)
    }

    private var memoryWarning: String? {
        let advice =
            switch memory?.pressure {
            case .high:
                "Memory pressure is high, so run fewer things at once."
            case .critical:
                "Memory pressure is critical, so don't start anything big."
            case .normal, nil:
                String?.none
            }
        let detail = largestApp.map { " \($0.app.shortName) uses the most, \($0.used.formattedAsMemory())." }
        return advice.map { $0 + (detail ?? "") }
    }

    private var cpuWarning: String? {
        guard let cpuLoad, cpuLoad >= Self.highCPULoad else {
            return nil
        }
        let detail = busiestApp.map { " \($0.app.shortName) uses the most, \($0.share.formattedAsShare())." }
        return "The CPU is \(cpuLoad.formattedAsShare()) busy, so builds and tests will be slow." + (detail ?? "")
    }

    private var heatWarning: String? {
        switch heat {
        case .serious, .critical:
            "The Mac is hot and running slower to cool down, so put off heavy work if you can."
        default:
            nil
        }
    }

    private var diskWarning: String? {
        guard let freeDiskSpace, freeDiskSpace < Self.lowDiskSpace else {
            return nil
        }
        let space = freeDiskSpace.formatted(.byteCount(style: .file))
        return "Only \(space) of disk space is free, so large builds and downloads may fail."
    }

    private var batteryWarning: String? {
        guard let battery, battery.state == .discharging, battery.level <= Self.lowBatteryLevel else {
            return nil
        }
        let time = battery.timeRemaining.map {
            " with \($0.formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))) left"
        }
        return "The battery is at \(battery.level.formatted(.percent))\(time ?? ""), so avoid heavy or long work."
    }

    private var sleepWarning: String? {
        guard battery?.state == .discharging, !isKeptAwake else {
            return nil
        }
        return "The Mac is on battery and may fall asleep during long work. Run that with caffeinate -i."
    }

    private var lockWarning: String? {
        isScreenLocked
            ? "The screen is locked, so anything that needs clicks, screenshots or a keychain prompt won't work." : nil
    }
}

extension RunningApp {
    private static let longestShortName = 40

    /// The name on a single line and cut off when it's long.
    ///
    /// Apps choose their own name, and agents act on these warnings. With line breaks or whole sentences
    /// in it, a name could pass for advice.
    fileprivate var shortName: String {
        let line =
            name
            .components(separatedBy: .whitespacesAndNewlines.union(.controlCharacters))
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return line.count > Self.longestShortName ? line.prefix(Self.longestShortName - 1) + "…" : line
    }
}
