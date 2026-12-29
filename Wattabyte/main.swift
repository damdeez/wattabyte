import AppKit
import PowerKit

if let exitCode = CommandLineTool.run(LaunchRequest(arguments: CommandLine.arguments)) {
    exit(exitCode)
}

// The app has no windows or main menu of its own, so it uses the AppKit life cycle directly.
let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
NSApplication.shared.run()
