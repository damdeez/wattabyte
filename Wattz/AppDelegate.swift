import AppKit
import PowerKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let monitor = PowerMonitor()
    private let appEnergyMonitor = AppEnergyMonitor()
    private let preferences = Preferences()
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItemController = StatusItemController(
            monitor: monitor,
            appEnergyMonitor: appEnergyMonitor,
            preferences: preferences
        )
        monitor.start()
        appEnergyMonitor.start()
    }
}
