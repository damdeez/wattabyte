# Working on Wattabyte

Wattabyte is a small menu bar app for macOS 27 that shows how much power a MacBook is getting or using, how busy its processors are, and how much memory is in use: AppKit and SwiftUI, Swift 6, no dependencies. Keep it small. Ask before adding a dependency, a setting or anything that uses the network.

## Commands

```bash
swift test --package-path PowerKit
swift format -i -r Wattabyte PowerKit/Sources PowerKit/Tests PowerKit/Package.swift              # format
swift format lint --strict -r Wattabyte PowerKit/Sources PowerKit/Tests PowerKit/Package.swift   # must be clean
```

This makes a copy with its own settings, `build/debug/Build/Products/Debug/Wattabyte.app`, that can run next to an installed Wattabyte. It's signed for your Mac only, so it needs no Apple account:

```bash
xcodebuild -project Wattabyte.xcodeproj -scheme Wattabyte -configuration Debug \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath build/debug \
    PRODUCT_BUNDLE_IDENTIFIER=fun.damir.WattabyteTest CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= -quiet build
```

`./Scripts/install.sh` replaces the copy in `/Applications` and restarts it. `./Scripts/package.sh` signs a release and sends it to Apple to notarize. Don't run either unless asked.

`main` only changes through pull requests. Work on a branch, open a pull request when the change is done, and leave merging to the maintainer. GitHub runs the format check, the tests and the build on each one, and Codex reviews it. Run them yourself first.

## Where things are

`PowerKit/` is a Swift package that reads and models power and memory data. It has no views, and it's where the tests are.

| File | What it does |
| --- | --- |
| `PowerMonitor.swift` | Takes a reading every second or two and keeps the history |
| `PowerReader.swift` | Puts one reading together from all the sources below |
| `PowerSnapshot.swift`, `Charger.swift`, `PowerHistory.swift` | Plain values |
| `PowerSourceParsing.swift` | Turns the dictionaries macOS returns into those values |
| `PortRegistry.swift`, `IORegistry.swift` | What the ports know about the charger and cable |
| `SMCConnection.swift`, `SMCValue.swift` | Live sensor readings |
| `AppUseMonitor.swift`, `ProcessUseReader.swift`, `ProcessUse.swift` | Reads the energy, CPU time and memory of every app's processes |
| `AppEnergyTracker.swift`, `AppCPUUse.swift`, `AppMemoryUse.swift` | Which apps use significant energy, and how much CPU and memory each app uses |
| `LoadMonitor.swift`, `LoadReader.swift`, `SystemLoad.swift` | How busy the CPU and GPU are |
| `MemoryMonitor.swift`, `MemoryReader.swift`, `MemoryUse.swift` | Memory in use, pressure and swap |
| `MachineState.swift`, `MachineStateReader.swift` | What `wattabyte check` warns about, and reading it |
| `LaunchRequest.swift` | Tells commands apart from launching the app |
| `Updates.swift` | Looks up the latest release, the only code that goes online |
| `StatusItemContent.swift` | The menu bar item's icons and text, and how watts are written |
| `CPowerKit/` | C declarations of undocumented system interfaces |

`Wattabyte/` is the app.

| File | What it does |
| --- | --- |
| `AppDelegate.swift`, `main.swift` | Launching |
| `CommandLineTool.swift` | The `wattabyte check` command, which is the app's own executable |
| `StatusItemController.swift` | The menu bar item: clicks, and opening and closing the dropdown |
| `StackedStatusImage.swift` | Draws the two small lines of the "Power + memory" menu bar item |
| `DropdownPanel.swift` | The dropdown's window: shape, position and fading out |
| `Preferences.swift`, `LoginItem.swift` | Saved settings and opening at login |
| `Dashboard/DashboardView.swift` | The dropdown's content, made of the other views in `Dashboard/` |
| `Dashboard/PreviewData.swift` | Sample data for Xcode previews |

## Rules that aren't obvious from the code

- **Any reading can be missing.** Most of the data comes from undocumented interfaces that differ between Macs, chargers and macOS versions. Keep those values optional, and hide a value or show "–" instead of guessing.
- **The SMC is only read, never written.** It also controls fans and charging.
- **Wattabyte shouldn't use much power itself.** It reads less often while the dropdown is closed, and drops the dropdown's views because hidden ones keep rendering.
- **What the Mac uses is worked out, not measured**, from the charger and the battery. The system sensor trails the others by a second, so with it the numbers wouldn't add up.
- **The dropdown copies the system's own.** `NSPopover` always draws an arrow, so it's a plain panel. Its corner radius and its gap below the menu bar were measured from the battery dropdown in macOS 27.
- **The dropdown opens and closes through `NSStatusItemExpandedInterfaceSession`.** To close it, cancel the session instead of the panel, or the menu bar thinks it's still open.
- **It only goes online when someone clicks "Check for updates".** The README promises that, so don't check by itself or send anything along.
- **The app can't be sandboxed**, because the SMC is out of reach from a sandbox.
- **Keep the signing identity.** macOS uses it to recognize the app after an update, and "Open at login" depends on that. Releases are signed with Developer ID and `install.sh` uses Apple Development, so switching between the two can turn it off.
- **`wattabyte check` stays quiet unless something is wrong.** Agents read its output on every message, so each warning has to be worth acting on and say what to do. It always exits with 0, because Claude Code ignores what a failing hook prints.
- **Keep real serial numbers out of the repository.** Chargers report theirs, so use made-up ones in tests, previews and screenshots.

## Style

Follow the [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/). `swift format` settles the layout, using `.swift-format`. Comments say why, not what. Text in the app is plain and in sentence case.

Add a test for each bug you fix. A test run only passed if it ends with "Test run with … passed": exit code 0 alone can mean it stopped early. Opening and closing the dropdown needs checking by hand, because macOS ignores simulated clicks on the menu bar item.
