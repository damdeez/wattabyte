import AppKit

// The app has no windows or main menu of its own, so it uses the AppKit life cycle directly.
let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
NSApplication.shared.run()
