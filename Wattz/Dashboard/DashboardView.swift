import PowerKit
import SwiftUI

/// The dropdown: a live reading, its recent history and the details behind it.
struct DashboardView: View {
    let monitor: PowerMonitor
    let appEnergyMonitor: AppEnergyMonitor
    @Bindable var preferences: Preferences

    var body: some View {
        let snapshot = monitor.snapshot

        VStack(alignment: .leading, spacing: 14) {
            HeadlineView(snapshot: snapshot)
            PowerChart(history: monitor.history, now: snapshot.date)
            PowerFlowView(snapshot: snapshot)
            AppEnergySection(significantUse: appEnergyMonitor.significantUse)
            if let battery = snapshot.battery {
                BatterySection(battery: battery)
            }
            if let charger = snapshot.charger {
                ChargerSection(charger: charger, isCharging: snapshot.battery?.state == .charging)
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
    DashboardView(monitor: .preview(.charging), appEnergyMonitor: AppEnergyMonitor(), preferences: Preferences())
}

#Preview("On battery") {
    DashboardView(monitor: .preview(.onBattery), appEnergyMonitor: AppEnergyMonitor(), preferences: Preferences())
}
#endif
