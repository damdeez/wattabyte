import Foundation

/// How much of the Mac's memory is in use at one moment.
public struct MemoryUse: Equatable, Sendable {
    /// How hard macOS has to work to free up memory. It says more than the amount in use, because
    /// macOS fills memory on purpose.
    public enum Pressure: Sendable {
        case normal
        case high
        case critical
    }

    /// The memory taken by apps and the system, in bytes. Leaves out cached files, which macOS can drop at any time.
    public var used: UInt64
    /// The memory installed, in bytes.
    public var total: UInt64
    public var pressure: Pressure?
    /// What was moved from memory to the disk, in bytes.
    public var swapUsed: UInt64?

    public init(used: UInt64, total: UInt64, pressure: Pressure? = nil, swapUsed: UInt64? = nil) {
        self.used = used
        self.total = total
        self.pressure = pressure
        self.swapUsed = swapUsed
    }

    /// Whether macOS reports that memory is running short.
    public var isUnderPressure: Bool {
        pressure == .high || pressure == .critical
    }
}

extension MemoryUse.Pressure {
    /// Decodes the level the kernel reports.
    init?(kernelLevel: Int32) {
        switch kernelLevel {
        case 1:
            self = .normal
        case 2:
            self = .high
        case 4:
            self = .critical
        default:
            return nil
        }
    }
}

extension UInt64 {
    /// This number of bytes in gigabytes of 1024³ bytes, which is how Macs count memory.
    var gigabytesOfMemory: Double {
        Double(self) / 1_073_741_824
    }

    /// Formats a number of bytes for the current locale, such as "18.2 GB".
    public func formattedAsMemory(fractionDigits: Int = 1, locale: Locale = .autoupdatingCurrent) -> String {
        Measurement(value: gigabytesOfMemory, unit: UnitInformationStorage.gigabytes).formatted(
            .measurement(
                width: .abbreviated,
                usage: .asProvided,
                numberFormatStyle: .number.precision(.fractionLength(fractionDigits))
            )
            .locale(locale)
        )
    }
}
