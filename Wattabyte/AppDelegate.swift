import AppKit
import PowerKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let monitor = PowerMonitor()
    private let loadMonitor = LoadMonitor()
    private let memoryMonitor = MemoryMonitor()
    private let appUseMonitor = AppUseMonitor()
    private let preferences = Preferences()
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItemController = StatusItemController(
            monitor: monitor,
            loadMonitor: loadMonitor,
            memoryMonitor: memoryMonitor,
            appUseMonitor: appUseMonitor,
            preferences: preferences
        )
        monitor.start()
        loadMonitor.start()
        memoryMonitor.start()
        appUseMonitor.start()
    }
}
