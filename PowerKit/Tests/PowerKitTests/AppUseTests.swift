import Darwin
import Testing

@testable import PowerKit

@Suite("App use")
@MainActor
struct AppUseTests {
    private struct StubReader: ProcessUseReading {
        let processes: [ProcessUse]

        func read() -> [ProcessUse] {
            processes
        }
    }

    private let browser = RunningApp(processID: 1, name: "Browser")
    private let music = RunningApp(processID: 2, name: "Music")
    private let notes = RunningApp(processID: 3, name: "Notes")

    private func process(_ id: pid_t, of app: RunningApp, memory: UInt64) -> ProcessUse {
        ProcessUse(id: .init(processID: id, startTime: 0), app: app, joules: 0, cpuSeconds: 0, memory: memory)
    }

    @Test("Adds up the memory of an app's processes and sorts by it")
    func memoryPerApp() {
        let monitor = AppUseMonitor(
            reader: StubReader(processes: [
                process(2, of: music, memory: 300),
                process(1, of: browser, memory: 200), process(10, of: browser, memory: 250),
            ]))
        #expect(monitor.memoryUse.isEmpty)

        monitor.refresh()
        #expect(monitor.memoryUse == [AppMemoryUse(app: browser, used: 450), AppMemoryUse(app: music, used: 300)])
    }

    @Test("Apps using the same amount of memory keep their order")
    func equalMemory() {
        let processes = [notes, browser, music].map { process($0.processID, of: $0, memory: 100) }
        #expect(AppMemoryUse.perApp(processes).map(\.app) == [browser, music, notes])
    }

    @Test("A process without an app counts towards the app that started it")
    func nearestApp() {
        // An app started an agent, which started a shell. Another process was started by the system.
        let parents: [pid_t: pid_t] = [30: 20, 20: 1, 40: 1]
        func app(for processID: pid_t) -> RunningApp? {
            SystemProcessUseReader.nearestApp(
                to: processID, app: { $0 == 20 ? browser : nil }, parent: { parents[$0] })
        }
        #expect(app(for: 20) == browser)
        #expect(app(for: 30) == browser)
        #expect(app(for: 40) == nil)
        #expect(app(for: 50) == nil)
    }

    @Test("Energy counters on this Mac only go up")
    func countersIncrease() {
        let reader = SystemProcessUseReader()
        let first = Dictionary(uniqueKeysWithValues: reader.read().map { ($0.id, $0.joules) })
        for process in reader.read() {
            #expect(process.joules >= first[process.id] ?? 0)
        }
    }
}
