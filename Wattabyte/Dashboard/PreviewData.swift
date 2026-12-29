#if DEBUG
    import AppKit
    import PowerKit

    extension PowerMonitor {
        static func preview(_ snapshot: PowerSnapshot) -> PowerMonitor {
            PowerMonitor(reader: PreviewReader(snapshot: snapshot))
        }
    }

    private struct PreviewReader: PowerReading {
        let snapshot: PowerSnapshot

        func read() -> PowerSnapshot {
            snapshot
        }
    }

    extension MemoryMonitor {
        static func preview(_ use: MemoryUse) -> MemoryMonitor {
            MemoryMonitor(reader: PreviewMemoryReader(use: use))
        }
    }

    private struct PreviewMemoryReader: MemoryReading {
        let use: MemoryUse

        func read() -> MemoryUse? {
            use
        }
    }

    extension MemoryUse {
        private static let gigabyte: UInt64 = 1 << 30

        static let relaxed = MemoryUse(
            used: gigabyte * 91 / 5, total: gigabyte * 48, pressure: .normal, swapUsed: 0
        )

        static let underPressure = MemoryUse(
            used: gigabyte * 204 / 5, total: gigabyte * 48, pressure: .high, swapUsed: gigabyte * 38 / 5
        )
    }

    extension LoadMonitor {
        static var preview: LoadMonitor {
            let monitor = LoadMonitor(reader: PreviewLoadReader())
            monitor.refresh()
            return monitor
        }
    }

    private final class PreviewLoadReader: LoadReading {
        private var busy: UInt32 = 0
        private var idle: UInt32 = 0

        func cpuTicks() -> CPUTicks? {
            busy += 23
            idle += 77
            return CPUTicks(busy: busy, idle: idle)
        }

        func gpuLoad() -> Double? {
            0.17
        }
    }

    extension AppUseMonitor {
        static var preview: AppUseMonitor {
            let monitor = AppUseMonitor(reader: PreviewProcessReader())
            // CPU use is the difference between two readings.
            monitor.refresh(at: .now - 5)
            monitor.refresh()
            return monitor
        }
    }

    private final class PreviewProcessReader: ProcessUseReading {
        private var cpuSeconds = 0.0

        func read() -> [ProcessUse] {
            // A sixth of all cores for the 5 seconds between readings.
            cpuSeconds += 5 * Double(ProcessInfo.processInfo.activeProcessorCount) / 6
            return [
                process(1, of: "Xcode", "com.apple.dt.Xcode", megabytes: 6554),
                process(2, of: "Messages", "com.apple.MobileSMS", megabytes: 1229),
                process(3, of: "Finder", "com.apple.finder", megabytes: 410),
            ]
        }

        /// The icon only shows for apps that are running. The others get a made-up process ID.
        private func process(
            _ number: pid_t, of name: String, _ bundleIdentifier: String, megabytes: UInt64
        ) -> ProcessUse {
            let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).first
            let app = RunningApp(processID: running?.processIdentifier ?? -number, name: name)
            return ProcessUse(
                id: .init(processID: app.processID, startTime: 0), app: app, joules: 0,
                cpuSeconds: number == 1 ? cpuSeconds : 0, memory: megabytes << 20
            )
        }
    }

    extension Charger {
        fileprivate static var preview: Charger {
            var charger = Charger(
                ratedWatts: 96, ratedLevel: ElectricalLevel(volts: 20.5, amps: 4.7), name: "96W USB-C Power Adapter",
                manufacturer: "Apple Inc.", model: "0x7002", serialNumber: "C4H000000000000000",
                hardwareVersion: "1.0", firmwareVersion: "01070051", id: 0x7002, family: 0xE000_400A
            )
            charger.port = ChargerPort(kind: "MagSafe 3", number: 1)
            charger.cable = Cable(manufacturer: "Apple", maximumWatts: 240)
            return charger
        }
    }

    extension PowerSnapshot {
        static let charging = PowerSnapshot(
            date: .now,
            source: .charger,
            inputWatts: 88.6,
            inputLevel: ElectricalLevel(volts: 20.4, amps: 4.34),
            systemWatts: 24.1,
            battery: Battery(
                level: 46, state: .charging, timeRemaining: .seconds(52 * 60), watts: 63.8,
                health: 96, cycleCount: 112, temperature: 33.4
            ),
            charger: .preview
        )

        static let onBattery = PowerSnapshot(
            date: .now,
            source: .battery,
            systemWatts: 9.2,
            battery: Battery(
                level: 82, state: .discharging, timeRemaining: .seconds(342 * 60), watts: -9.2,
                health: 100, cycleCount: 5, temperature: 28
            )
        )
    }
#endif
