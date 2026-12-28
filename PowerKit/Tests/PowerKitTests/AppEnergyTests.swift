import Foundation
import Testing

@testable import PowerKit

@Suite("App energy")
struct AppEnergyTrackerTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)
    private let browser = RunningApp(processID: 1, name: "Browser")
    private let music = RunningApp(processID: 2, name: "Music")

    private func process(_ id: pid_t, of app: RunningApp, joules: Double, startTime: UInt64 = 0) -> ProcessEnergy {
        ProcessEnergy(id: .init(processID: id, startTime: startTime), app: app, joules: joules)
    }

    @Test("Adds up an app's processes and sorts by power")
    func groupsProcesses() {
        var tracker = AppEnergyTracker()
        tracker.record(
            [
                process(1, of: browser, joules: 100), process(10, of: browser, joules: 50),
                process(2, of: music, joules: 0),
            ], at: start)
        #expect(tracker.significantUse.isEmpty)

        tracker.record(
            [
                process(1, of: browser, joules: 110), process(10, of: browser, joules: 55),
                process(2, of: music, joules: 20),
            ], at: start + 5)
        #expect(
            tracker.significantUse == [
                AppEnergyUse(app: music, watts: 4),
                AppEnergyUse(app: browser, watts: 3),
            ])
    }

    @Test("Averages over the window, so a short spike fades out")
    func averages() {
        var tracker = AppEnergyTracker(window: 20)
        tracker.record([process(2, of: music, joules: 0)], at: start)
        tracker.record([process(2, of: music, joules: 40)], at: start + 10)
        #expect(tracker.significantUse.first?.watts == 4)

        tracker.record([process(2, of: music, joules: 40)], at: start + 20)
        #expect(tracker.significantUse.first?.watts == 2)

        tracker.record([process(2, of: music, joules: 40)], at: start + 30)
        #expect(tracker.significantUse.isEmpty)
    }

    @Test(
        "An app needs 1 W to be listed but only 0.7 W to stay",
        arguments: [
            (first: 0.9, second: 0.9, isListed: false),
            (first: 1.2, second: 0.8, isListed: true),
            (first: 1.2, second: 0.5, isListed: false),
        ])
    func threshold(first: Double, second: Double, isListed: Bool) {
        var tracker = AppEnergyTracker(window: 10)
        tracker.record([process(2, of: music, joules: 0)], at: start)
        tracker.record([process(2, of: music, joules: first * 10)], at: start + 10)
        tracker.record([process(2, of: music, joules: (first + second) * 10)], at: start + 20)
        #expect(tracker.significantUse.isEmpty == !isListed)
    }

    @Test("A new process that reuses an ID starts from zero")
    func reusedProcessID() {
        var tracker = AppEnergyTracker()
        tracker.record([process(2, of: music, joules: 500)], at: start)
        tracker.record([process(2, of: music, joules: 15, startTime: 1)], at: start + 5)
        #expect(tracker.significantUse.first?.watts == 3)
    }

    @Test("Apps that quit disappear at once")
    func quitApp() {
        var tracker = AppEnergyTracker()
        tracker.record([process(2, of: music, joules: 0)], at: start)
        tracker.record([process(2, of: music, joules: 50)], at: start + 5)
        tracker.record([process(1, of: browser, joules: 0)], at: start + 10)
        #expect(tracker.significantUse.isEmpty)
    }

    @Test("Time asleep doesn't count")
    func sleep() {
        var tracker = AppEnergyTracker()
        tracker.record([process(2, of: music, joules: 0)], at: start)
        tracker.record([process(2, of: music, joules: 10)], at: start + 3600)
        tracker.record([process(2, of: music, joules: 30)], at: start + 3605)
        #expect(tracker.significantUse.first?.watts == 4)
    }
}

@Suite("Process energy reader")
@MainActor
struct SystemProcessEnergyReaderTests {
    @Test("Counters on this Mac only go up")
    func countersIncrease() {
        let reader = SystemProcessEnergyReader()
        let first = Dictionary(uniqueKeysWithValues: reader.read().map { ($0.id, $0.joules) })
        for process in reader.read() {
            #expect(process.joules >= first[process.id] ?? 0)
        }
    }
}
