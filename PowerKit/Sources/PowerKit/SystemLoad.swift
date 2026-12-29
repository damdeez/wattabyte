import Foundation

/// How busy the Mac's processors are at one moment, from 0 to 1.
public struct SystemLoad: Equatable, Sendable {
    /// The average over all CPU cores.
    public var cpu: Double?
    public var gpu: Double?

    public init(cpu: Double? = nil, gpu: Double? = nil) {
        self.cpu = cpu
        self.gpu = gpu
    }
}

/// The time all CPU cores have spent since the Mac started, in ticks of the kernel's clock.
public struct CPUTicks: Equatable, Sendable {
    // The kernel counts in 32 bits, so these start over at zero every few weeks.
    let busy: UInt32
    let idle: UInt32

    public init(busy: UInt32, idle: UInt32) {
        self.busy = busy
        self.idle = idle
    }

    /// The share of time the cores were busy since an earlier reading, or `nil` if no time has passed.
    func load(since earlier: CPUTicks) -> Double? {
        let busy = Double(busy &- earlier.busy)
        let idle = Double(idle &- earlier.idle)
        return busy + idle > 0 ? busy / (busy + idle) : nil
    }
}

extension Double {
    /// Formats a share for the current locale, such as "17%".
    public func formattedAsShare(locale: Locale = .autoupdatingCurrent) -> String {
        formatted(.percent.precision(.fractionLength(0)).locale(locale))
    }
}
