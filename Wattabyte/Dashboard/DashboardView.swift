import PowerKit
import SwiftUI

/// The dropdown: a live reading, its recent history and the details behind it.
struct DashboardView: View {
    let monitor: PowerMonitor
    let loadMonitor: LoadMonitor
    let memoryMonitor: MemoryMonitor
    let appUseMonitor: AppUseMonitor
    @Bindable var preferences: Preferences

    /// The details scroll when they don't fit in this height.
    var maximumHeight = CGFloat.infinity

    var body: some View {
        HeightLimit(maximum: maximumHeight) {
            VStack(spacing: 0) {
                ScrollView {
                    details
                        .padding([.horizontal, .top], 16)
                        .padding(.bottom, 14)
                }
                .scrollBounceBehavior(.basedOnSize)

                // Stays in view, so the app can always be quit from here.
                VStack(spacing: 14) {
                    Divider()
                    FooterView(displayMode: $preferences.displayMode)
                }
                .padding([.horizontal, .bottom], 16)
            }
        }
        .frame(width: 320)
    }

    private var details: some View {
        let snapshot = monitor.snapshot

        return VStack(alignment: .leading, spacing: 14) {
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
            LoadSection(load: loadMonitor.load, busiestApp: appUseMonitor.cpuUse.first)
            if let memory = memoryMonitor.use {
                MemorySection(memory: memory, appUse: appUseMonitor.memoryUse)
            }
        }
    }
}

#if DEBUG
    #Preview("Charging") {
        DashboardView(
            monitor: .preview(.charging), loadMonitor: .preview, memoryMonitor: .preview(.relaxed),
            appUseMonitor: .preview, preferences: Preferences()
        )
    }

    #Preview("On battery") {
        DashboardView(
            monitor: .preview(.onBattery), loadMonitor: .preview, memoryMonitor: .preview(.underPressure),
            appUseMonitor: .preview, preferences: Preferences()
        )
    }
#endif
