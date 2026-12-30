import OSLog
import PowerKit
import SwiftUI

/// The app's version, and a way to look for a newer one. It never looks by itself.
struct UpdateRow: View {
    private enum Status {
        case unknown
        case checking
        case checked(Updates.Result)
        case failed
    }

    @State private var status = Status.unknown

    var body: some View {
        HStack {
            Text(description)
                .monospacedDigit()
                .foregroundStyle(.secondary)
            Spacer()
            if case .checked(.available) = status {
                Link("Download", destination: Updates.page)
            } else {
                Button("Check for updates", action: check)
                    .buttonStyle(.link)
                    .disabled(isChecking)
                    .help("Asks GitHub for the latest version")
            }
        }
        .font(.caption)
    }

    private var isChecking: Bool {
        if case .checking = status { true } else { false }
    }

    private var description: LocalizedStringKey {
        switch status {
        case .unknown:
            "Version \(Updates.currentVersion)"
        case .checking:
            "Checking…"
        case .checked(.upToDate):
            "Version \(Updates.currentVersion) is the latest"
        case .checked(.available(let version)):
            "Version \(version) is available"
        case .failed:
            "Couldn't check for updates"
        }
    }

    private func check() {
        status = .checking
        Task {
            do {
                status = .checked(try await Updates.check())
            } catch {
                Logger(category: "Updates").error("Couldn't check for updates: \(error)")
                status = .failed
            }
        }
    }
}
