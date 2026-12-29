import Darwin
import Foundation

/// Something that can tell how busy the Mac's processors are.
@MainActor
public protocol LoadReading {
    func cpuTicks() -> CPUTicks?
    /// The share of the GPU in use right now, from 0 to 1.
    func gpuLoad() -> Double?
}

/// Reads the CPU's counters from the kernel, and the GPU's load from what its driver reports.
@MainActor
public final class SystemLoadReader: LoadReading {
    // Every call to `mach_host_self` takes another reference to the port, so it's called once.
    private let host = mach_host_self()

    public init() {}

    public func cpuTicks() -> CPUTicks? {
        var info = host_cpu_load_info()
        let capacity = MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size
        var count = mach_msg_type_number_t(capacity)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else {
            return nil
        }
        let (user, system, idle, nice) = info.cpu_ticks
        return CPUTicks(busy: user &+ system &+ nice, idle: idle)
    }

    public func gpuLoad() -> Double? {
        // Reading every property of the driver takes 50 times as long as reading this one.
        IORegistry.values(of: "PerformanceStatistics", ofClass: "IOAccelerator")
            .compactMap { ($0 as? PowerProperties).flatMap(Self.gpuLoad(in:)) }
            .max()
    }

    /// The driver's statistics aren't documented, so anything unexpected counts as missing.
    nonisolated static func gpuLoad(in statistics: PowerProperties) -> Double? {
        guard let percent = statistics["Device Utilization %"] as? Int, (0...100).contains(percent) else {
            return nil
        }
        return Double(percent) / 100
    }
}
