import PowerKit
import SwiftUI

/// How busy the processors are, and the app using the most CPU.
struct LoadSection: View {
    let load: SystemLoad
    let busiestApp: AppCPUUse?

    var body: some View {
        DetailSection(title: "Processors") {
            DetailRow("CPU", load.cpu?.formattedAsShare() ?? "–")
            DetailRow("Busiest app", busiestApp.map { "\($0.app.name) · \($0.share.formattedAsShare())" })
                .help("Its share of the whole CPU, including helper processes")
            DetailRow("GPU", load.gpu?.formattedAsShare())
        }
    }
}
