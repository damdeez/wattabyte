import Darwin
import Foundation

/// Something that can take a reading of the Mac's memory.
@MainActor
public protocol MemoryReading {
    func read() -> MemoryUse?
}

/// Reads memory use from this Mac's kernel.
@MainActor
public final class SystemMemoryReader: MemoryReading {
    // Every call to `mach_host_self` takes another reference to the port, so it's called once.
    private let host = mach_host_self()

    public init() {}

    public func read() -> MemoryUse? {
        guard let statistics = statistics() else {
            return nil
        }
        return MemoryUse(
            used: Self.usedPages(statistics) * UInt64(getpagesize()),
            total: ProcessInfo.processInfo.physicalMemory,
            pressure: Self.value(of: "kern.memorystatus_vm_pressure_level", initial: Int32(0))
                .flatMap(MemoryUse.Pressure.init(kernelLevel:)),
            swapUsed: Self.value(of: "vm.swapusage", initial: xsw_usage())?.xsu_used
        )
    }

    /// The pages Activity Monitor counts as used: app memory, wired memory and compressed memory.
    nonisolated static func usedPages(_ statistics: vm_statistics64) -> UInt64 {
        let anonymous = UInt64(statistics.internal_page_count)
        // The kernel updates its counters one by one, so they can briefly disagree.
        let app = anonymous - min(anonymous, UInt64(statistics.purgeable_count))
        return app + UInt64(statistics.wire_count) + UInt64(statistics.compressor_page_count)
    }

    private func statistics() -> vm_statistics64? {
        var statistics = vm_statistics64()
        let capacity = MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size
        var count = mach_msg_type_number_t(capacity)
        let result = withUnsafeMutablePointer(to: &statistics) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        return result == KERN_SUCCESS ? statistics : nil
    }

    /// The kernel's value with this name, or `nil` if it's missing or has another size than expected.
    private static func value<Value: BitwiseCopyable>(of name: String, initial: Value) -> Value? {
        var value = initial
        var size = MemoryLayout<Value>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0, size == MemoryLayout<Value>.size else {
            return nil
        }
        return value
    }
}
