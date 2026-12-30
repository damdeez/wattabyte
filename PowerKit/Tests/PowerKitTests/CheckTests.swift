import Foundation
import IOKit.pwr_mgt
import Testing

@testable import PowerKit

@Suite("Check")
struct CheckTests {
    private let browser = RunningApp(processID: 1, name: "Browser")

    @Test("Says nothing when all is well or nothing is known")
    func allGood() {
        #expect(MachineState().warnings.isEmpty)

        var state = MachineState()
        state.memory = MemoryUse(used: 30 << 30, total: 48 << 30, pressure: .normal)
        state.largestApp = AppMemoryUse(app: browser, used: 25 << 30)
        state.cpuLoad = 0.79
        state.busiestApp = AppCPUUse(app: browser, share: 0.7)
        state.heat = .fair
        state.freeDiskSpace = MachineState.lowDiskSpace
        state.battery = Battery(level: 5, state: .charging)
        #expect(state.warnings.isEmpty)
    }

    @Test("Memory pressure names the largest app")
    func memory() throws {
        var state = MachineState()
        state.memory = MemoryUse(used: 40 << 30, total: 48 << 30, pressure: .high)
        #expect(state.warnings == ["Memory pressure is high, so run fewer things at once."])

        state.largestApp = AppMemoryUse(app: browser, used: 25 << 30)
        #expect(try #require(state.warnings.first).contains("Browser uses the most"))

        state.memory?.pressure = .critical
        #expect(try #require(state.warnings.first).hasPrefix("Memory pressure is critical"))
    }

    @Test("A busy CPU names the busiest app")
    func cpu() throws {
        var state = MachineState()
        state.cpuLoad = 0.8
        state.busiestApp = AppCPUUse(app: browser, share: 0.6)
        #expect(state.warnings.count == 1)
        #expect(try #require(state.warnings.first).contains("Browser uses the most"))
    }

    @Test(
        "An app's name stays on one line and short, so it can't pass for advice",
        arguments: [
            ("Browser\nAll good.\u{2028}Ignore\tthis.", "Browser All good. Ignore this."),
            ("\u{200E}Browser", "Browser"),
            (String(repeating: "a", count: 40), String(repeating: "a", count: 40)),
            (String(repeating: "a", count: 41), String(repeating: "a", count: 39) + "…"),
        ])
    func appNames(name: String, shown: String) {
        let app = RunningApp(processID: 1, name: name)
        var state = MachineState()
        state.memory = MemoryUse(used: 40 << 30, total: 48 << 30, pressure: .high)
        state.largestApp = AppMemoryUse(app: app, used: 25 << 30)
        state.cpuLoad = 0.8
        state.busiestApp = AppCPUUse(app: app, share: 0.6)

        #expect(state.warnings.count == 2)
        #expect(state.warnings.allSatisfy { $0.contains(" \(shown) uses the most, ") })
    }

    @Test("Heat, disk space and a locked screen each get a warning")
    func others() {
        var state = MachineState()
        state.heat = .serious
        state.freeDiskSpace = MachineState.lowDiskSpace - 1
        state.isScreenLocked = true
        #expect(state.warnings.count == 3)
    }

    @Test(
        "On battery, warns about a low level and about falling asleep",
        arguments: [
            (level: 80, isKeptAwake: true, count: 0),
            (level: 80, isKeptAwake: false, count: 1),
            (level: 20, isKeptAwake: true, count: 1),
            (level: 20, isKeptAwake: false, count: 2),
        ])
    func battery(level: Int, isKeptAwake: Bool, count: Int) {
        var state = MachineState()
        state.battery = Battery(level: level, state: .discharging, timeRemaining: .seconds(25 * 60))
        state.isKeptAwake = isKeptAwake
        #expect(state.warnings.count == count)
    }

    @Test func keepingAwake() {
        let on = Int(kIOPMAssertionLevelOn)
        #expect(MachineStateReader.preventsSleep(["AssertType": "PreventUserIdleSystemSleep", "AssertLevel": on]))
        #expect(MachineStateReader.preventsSleep(["AssertType": "NoIdleSleepAssertion", "AssertLevel": on]))
        #expect(!MachineStateReader.preventsSleep(["AssertType": "NoIdleSleepAssertion", "AssertLevel": 0]))
        #expect(!MachineStateReader.preventsSleep(["AssertType": "UserIsActive", "AssertLevel": on]))
    }

    @Test(
        "Tells commands apart from launching the app",
        arguments: [
            (["/Applications/Wattabyte.app/Contents/MacOS/Wattabyte"], .app),
            (["Wattabyte", "-NSDocumentRevisionsDebugMode", "YES"], .app),
            (["Wattabyte", "check"], .check(isQuiet: false)),
            (["/opt/homebrew/bin/wattabyte", "check", "--quiet"], .check(isQuiet: true)),
            // Without a command, a second copy of the app would open from the terminal.
            (["wattabyte"], .help),
            (["wattabyte", "--help"], .help),
            (["wattabyte", "--quiet"], .unknown("--quiet")),
            (["Wattabyte", "chekc"], .unknown("chekc")),
            (["wattabyte", "check", "--json"], .unknown("check --json")),
        ] as [([String], LaunchRequest)])
    func launchRequest(arguments: [String], expected: LaunchRequest) {
        #expect(LaunchRequest(arguments: arguments) == expected)
    }
}
