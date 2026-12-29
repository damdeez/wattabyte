#if DEBUG
    import Foundation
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
