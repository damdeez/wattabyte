import Foundation
import IOKit

enum IORegistry {
    /// The properties of every registered service of a class.
    static func properties(ofClass name: String) -> [PowerProperties] {
        services(ofClass: name) { service in
            var properties: Unmanaged<CFMutableDictionary>?
            guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == kIOReturnSuccess
            else {
                return nil
            }
            return properties?.takeRetainedValue() as? PowerProperties
        }
    }

    /// One property of every registered service of a class, which is much faster than reading them all.
    static func values(of property: String, ofClass name: String) -> [Any] {
        services(ofClass: name) { service in
            IORegistryEntryCreateCFProperty(service, property as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        }
    }

    private static func services<Value>(ofClass name: String, read: (io_object_t) -> Value?) -> [Value] {
        var iterator: io_iterator_t = IO_OBJECT_NULL
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(name), &iterator) == kIOReturnSuccess
        else {
            return []
        }
        defer {
            IOObjectRelease(iterator)
        }

        var result: [Value] = []
        while case let service = IOIteratorNext(iterator), service != IO_OBJECT_NULL {
            if let value = read(service) {
                result.append(value)
            }
            IOObjectRelease(service)
        }
        return result
    }
}
