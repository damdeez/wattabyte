import AppKit
import PowerKit
import SwiftUI

/// The app's few settings and the Quit button.
struct FooterView: View {
    @Binding var displayMode: DisplayMode

    @State private var opensAtLogin = LoginItem.isEnabled
    @State private var loginItemFailed = false

    var body: some View {
        VStack(spacing: 10) {
            LabeledContent("Menu bar shows") {
                Picker("Menu bar shows", selection: $displayMode) {
                    Text("Battery").tag(DisplayMode.battery)
                    Text("Power").tag(DisplayMode.power)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .help("You can also right-click the menu bar item to switch")
            }
            .labeledContentStyle(.spread)

            HStack {
                Toggle("Open at login", isOn: $opensAtLogin)
                    .toggleStyle(.checkbox)
                    .onChange(of: opensAtLogin) { _, isOn in
                        if isOn != LoginItem.isEnabled {
                            changeLoginItem(to: isOn)
                        }
                    }
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
            }

            if loginItemFailed {
                Text(
                    "macOS didn't allow this change. You can add Wattz yourself in System Settings > General > Login Items."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func changeLoginItem(to isEnabled: Bool) {
        do {
            try LoginItem.setEnabled(isEnabled)
            loginItemFailed = false
        } catch {
            loginItemFailed = true
        }
        opensAtLogin = LoginItem.isEnabled
    }
}
