import Foundation
import Testing

@testable import PowerKit

@Suite("Load")
@MainActor
struct LoadTests {
    private final class StubReader: LoadReading {
        var ticks: CPUTicks?
        var gpu: Double?

        func cpuTicks() -> CPUTicks? {
            ticks
        }

        func gpuLoad() -> Double? {
            gpu
        }
    }

    @Test("CPU load is the busy share of the time since the reading before")
    func cpuLoad() {
        let reader = StubReader()
        reader.ticks = CPUTicks(busy: 1000, idle: 5000)
        reader.gpu = 0.4
        let monitor = LoadMonitor(reader: reader)
        #expect(monitor.load == SystemLoad(cpu: nil, gpu: 0.4))

        reader.ticks = CPUTicks(busy: 1025, idle: 5075)
        monitor.refresh()
        #expect(monitor.load == SystemLoad(cpu: 0.25, gpu: 0.4))
    }

    @Test("Counters that start over at zero don't crash or distort the load")
    func overflow() {
        let earlier = CPUTicks(busy: .max - 9, idle: .max - 29)
        #expect(CPUTicks(busy: 10, idle: 30).load(since: earlier) == 0.25)
    }

    @Test("Missing readings stay missing")
    func missingReadings() {
        let reader = StubReader()
        let monitor = LoadMonitor(reader: reader)
        reader.ticks = CPUTicks(busy: 10, idle: 10)
        monitor.refresh()
        #expect(monitor.load == SystemLoad())
        monitor.refresh()
        #expect(monitor.load == SystemLoad())
    }

    @Test func gpuStatistics() {
        #expect(SystemLoadReader.gpuLoad(in: ["Device Utilization %": 17]) == 0.17)
        #expect(SystemLoadReader.gpuLoad(in: ["Device Utilization %": 4000]) == nil)
        #expect(SystemLoadReader.gpuLoad(in: [:]) == nil)
    }

    @Test("The CPU counters on this Mac can be read")
    func readsThisMac() throws {
        let ticks = try #require(SystemLoadReader().cpuTicks())
        #expect(ticks.idle > 0)
    }

    @Test func formatsShares() {
        #expect(0.174.formattedAsShare(locale: Locale(identifier: "en_US")) == "17%")
    }
}

@Suite("App CPU use")
struct AppCPUTrackerTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)
    private let browser = RunningApp(processID: 1, name: "Browser")
    private let music = RunningApp(processID: 2, name: "Music")

    private func process(_ id: pid_t, of app: RunningApp, cpuSeconds: Double) -> ProcessUse {
        ProcessUse(id: .init(processID: id, startTime: 0), app: app, joules: 0, cpuSeconds: cpuSeconds, memory: 0)
    }

    @Test("Adds up an app's processes as a share of all cores")
    func sharePerApp() {
        var tracker = AppCPUTracker(coreCount: 10)
        tracker.record([process(1, of: browser, cpuSeconds: 100), process(2, of: music, cpuSeconds: 7)], at: start)
        #expect(tracker.use.isEmpty)

        tracker.record(
            [
                process(2, of: music, cpuSeconds: 7), process(1, of: browser, cpuSeconds: 110),
                // Started since the last reading.
                process(10, of: browser, cpuSeconds: 2.5),
            ], at: start + 5)
        #expect(tracker.use == [AppCPUUse(app: browser, share: 0.25)])
    }

    @Test("Time asleep doesn't count")
    func sleep() {
        var tracker = AppCPUTracker(coreCount: 1)
        tracker.record([process(2, of: music, cpuSeconds: 0)], at: start)
        tracker.record([process(2, of: music, cpuSeconds: 10)], at: start + 3600)
        #expect(tracker.use.isEmpty)
    }
}
