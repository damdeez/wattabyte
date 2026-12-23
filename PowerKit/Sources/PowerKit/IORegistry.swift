import Foundation
import IOKit

enum IORegistry {
    /// The properties of every registered service of a class.
    static func properties(ofClass name: String) -> [PowerProperties] {
        var iterator: io_iterator_t = IO_OBJECT_NULL
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(name), &iterator) == kIOReturnSuccess else {
            return []
        }
        defer {
            IOObjectRelease(iterator)
        }

        var result: [PowerProperties] = []
        while case let service = IOIteratorNext(iterator), service != IO_OBJECT_NULL {
            var properties: Unmanaged<CFMutableDictionary>?
            if
                IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == kIOReturnSuccess,
                let properties = properties?.takeRetainedValue() as? PowerProperties
            {
                result.append(properties)
            }
            IOObjectRelease(service)
        }
        return result
    }
}
