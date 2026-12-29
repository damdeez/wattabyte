import PowerKit
import SwiftUI

struct MemorySection: View {
    let memory: MemoryUse

    var body: some View {
        DetailSection(title: "Memory") {
            DetailRow("In use", inUse)
            DetailRow("Pressure", memory.pressure?.name)
            DetailRow("Swap used", memory.swapUsed?.formattedAsMemory())
        }
    }

    private var inUse: String {
        let used = memory.used.formattedAsMemory()
        let total = memory.total.formattedAsMemory(fractionDigits: 0)
        return String(localized: "\(used) of \(total)")
    }
}

extension MemoryUse.Pressure {
    fileprivate var name: String {
        switch self {
        case .normal:
            String(localized: "Normal")
        case .high:
            String(localized: "High")
        case .critical:
            String(localized: "Critical")
        }
    }
}
