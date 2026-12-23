import Foundation

/// A four-character code, as used for SMC key names and data types.
struct FourCharacterCode: Hashable, Sendable, ExpressibleByStringLiteral {
    let rawValue: UInt32

    init(rawValue: UInt32) {
        self.rawValue = rawValue
    }

    init(stringLiteral value: StaticString) {
        precondition(value.utf8CodeUnitCount == 4, "SMC codes have exactly four characters")
        rawValue = value.withUTF8Buffer { buffer in
            buffer.reduce(0) { $0 << 8 | UInt32($1) }
        }
    }
}

/// A raw sensor value and the type the SMC says it has.
struct SMCValue: Equatable, Sendable {
    let type: FourCharacterCode
    let bytes: [UInt8]

    /// The value as a number, or `nil` for a type this app has no use for.
    ///
    /// Values are little-endian on Apple silicon, the only architecture macOS 27 runs on.
    var number: Double? {
        switch type {
        case "flt ":
            guard let bits = integer(as: UInt32.self) else {
                return nil
            }
            let value = Double(Float(bitPattern: bits))
            return value.isFinite ? value : nil
        case "ui8 ":
            return integer(as: UInt8.self).map(Double.init)
        case "ui16":
            return integer(as: UInt16.self).map(Double.init)
        case "ui32":
            return integer(as: UInt32.self).map(Double.init)
        case "si16":
            return integer(as: Int16.self).map(Double.init)
        default:
            return nil
        }
    }

    private func integer<Value: FixedWidthInteger>(as _: Value.Type) -> Value? {
        guard bytes.count == MemoryLayout<Value>.size else {
            return nil
        }
        return bytes.reversed().reduce(0) { $0 << 8 | Value(truncatingIfNeeded: $1) }
    }
}
