import PowerKit
import SwiftUI

/// How much memory is in use, and the apps using the most of it.
struct MemorySection: View {
    /// Kept short, because the dropdown has to fit on a MacBook's screen.
    private static let maximumAppCount = 3

    let memory: MemoryUse
    let appUse: [AppMemoryUse]

    var body: some View {
        DetailSection(title: "Memory") {
            DetailRow("In use", inUse)
            DetailRow("Pressure", memory.pressure?.name)
            DetailRow("Swap used", memory.swapUsed?.formattedAsMemory())
            ForEach(appUse.prefix(Self.maximumAppCount)) { use in
                AppRow(app: use.app, value: use.used.formattedAsMemory())
                    .help("Includes the app's helper processes")
            }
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
