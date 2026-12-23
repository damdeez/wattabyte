import CPowerKit
import IOKit

/// A read-only connection to the System Management Controller.
///
/// The SMC is the only source of power readings that updates every second: the battery's
/// I/O Registry entry refreshes about once a minute. The interface is undocumented, so
/// callers must treat every reading as optional.
final class SMCConnection {
    private enum Command {
        static let readValue: UInt8 = 5
        static let readKeyInfo: UInt8 = 9
    }

    private static let handleMessageSelector: UInt32 = 2

    private let connection: io_connect_t
    private var keyInfoCache: [FourCharacterCode: SMCKeyInfo] = [:]

    init?() {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != IO_OBJECT_NULL else {
            return nil
        }
        defer {
            IOObjectRelease(service)
        }

        var connection: io_connect_t = IO_OBJECT_NULL
        guard IOServiceOpen(service, mach_task_self_, 0, &connection) == kIOReturnSuccess else {
            return nil
        }
        self.connection = connection
    }

    deinit {
        IOServiceClose(connection)
    }

    /// Reads the current value of a sensor, or `nil` if this Mac doesn't have it.
    func number(for key: FourCharacterCode) -> Double? {
        guard let keyInfo = keyInfo(for: key) else {
            return nil
        }

        var request = SMCMessage()
        request.key = key.rawValue
        request.keyInfo.dataSize = keyInfo.dataSize
        request.command = Command.readValue

        guard let response = send(request) else {
            return nil
        }
        let bytes = withUnsafeBytes(of: response.bytes) { Array($0.prefix(Int(keyInfo.dataSize))) }
        return SMCValue(type: FourCharacterCode(rawValue: keyInfo.dataType), bytes: bytes).number
    }

    private func keyInfo(for key: FourCharacterCode) -> SMCKeyInfo? {
        if let cached = keyInfoCache[key] {
            return cached
        }

        var request = SMCMessage()
        request.key = key.rawValue
        request.command = Command.readKeyInfo

        guard let keyInfo = send(request)?.keyInfo else {
            return nil
        }
        keyInfoCache[key] = keyInfo
        return keyInfo
    }

    private func send(_ request: SMCMessage) -> SMCMessage? {
        var request = request
        var response = SMCMessage()
        var responseSize = MemoryLayout<SMCMessage>.size

        let status = IOConnectCallStructMethod(
            connection,
            Self.handleMessageSelector,
            &request,
            MemoryLayout<SMCMessage>.size,
            &response,
            &responseSize
        )
        guard status == kIOReturnSuccess, response.result == 0 else {
            return nil
        }
        return response
    }
}
