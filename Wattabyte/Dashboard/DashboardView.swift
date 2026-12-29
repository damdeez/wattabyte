import PowerKit
import SwiftUI

/// The dropdown: a live reading, its recent history and the details behind it.
struct DashboardView: View {
    let monitor: PowerMonitor
    let memoryMonitor: MemoryMonitor
    let appUseMonitor: AppUseMonitor
    @Bindable var preferences: Preferences

    var body: some View {
        let snapshot = monitor.snapshot

        VStack(alignment: .leading, spacing: 14) {
            HeadlineView(snapshot: snapshot)
            PowerChart(history: monitor.history, now: snapshot.date)
            PowerFlowView(snapshot: snapshot)
            AppEnergySection(significantUse: appUseMonitor.significantEnergyUse)
            if let battery = snapshot.battery {
                BatterySection(battery: battery)
            }
            if let charger = snapshot.charger {
                ChargerSection(charger: charger, snapshot: snapshot)
            }
            if let memory = memoryMonitor.use {
                MemorySection(memory: memory, appUse: appUseMonitor.memoryUse)
            }
            Divider()
            FooterView(displayMode: $preferences.displayMode)
        }
        .padding(16)
        .frame(width: 320)
    }
}

#if DEBUG
    #Preview("Charging") {
        DashboardView(
            monitor: .preview(.charging), memoryMonitor: .preview(.relaxed),
            appUseMonitor: .preview, preferences: Preferences()
        )
    }

    #Preview("On battery") {
        DashboardView(
            monitor: .preview(.onBattery), memoryMonitor: .preview(.underPressure),
            appUseMonitor: .preview, preferences: Preferences()
        )
    }
#endif
