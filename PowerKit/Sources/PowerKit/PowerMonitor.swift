import Foundation
import IOKit.ps
import Observation
import notify

/// Keeps an up-to-date power reading and a short history of it.
@MainActor
@Observable
public final class PowerMonitor {
    public enum UpdateRate: Sendable {
        /// Someone is looking at the details.
        case live
        /// Only the menu bar is visible, so go easier on the battery.
        case background

        var interval: Duration {
            switch self {
            case .live:
                .seconds(1)
            case .background:
                .seconds(2)
            }
        }
    }

    public private(set) var snapshot: PowerSnapshot
    public private(set) var history = PowerHistory()

    @ObservationIgnored public var updateRate = UpdateRate.background {
        didSet {
            if updateRate != oldValue, updates != nil {
                start()
            }
        }
    }

    @ObservationIgnored private let reader: any PowerReading
    @ObservationIgnored private var updates: Task<Void, Never>?
    @ObservationIgnored private var notificationToken = NOTIFY_TOKEN_INVALID

    public init(reader: any PowerReading = SystemPowerReader()) {
        self.reader = reader
        snapshot = reader.read()
        history.append(snapshot)
    }

    /// Starts taking readings at the current update rate.
    public func start() {
        updates?.cancel()
        updates = Task { [weak self, interval = updateRate.interval] in
            while !Task.isCancelled {
                self?.refresh()
                try? await Task.sleep(for: interval, tolerance: interval / 10)
            }
        }
        observePowerSourceChanges()
    }

    /// Takes a reading right away.
    public func refresh() {
        snapshot = reader.read()
        history.append(snapshot)
    }

    /// Reacts to plugging in or unplugging at once instead of at the next reading.
    private func observePowerSourceChanges() {
        guard notificationToken == NOTIFY_TOKEN_INVALID else {
            return
        }
        notify_register_dispatch(kIOPSNotifyPowerSource, &notificationToken, .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refresh()
            }
        }
    }
}
