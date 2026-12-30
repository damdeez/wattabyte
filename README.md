# Wattabyte ⚡️

A menu bar app for macOS 27 that shows how much power your MacBook is getting or using, how busy its CPU and GPU are, and how much memory is in use.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Screenshots/menu-bar-dark.png">
  <img src="Screenshots/menu-bar-light.png" width="712" alt="Wattabyte in the menu bar: battery level, watts from the charger, and watts above memory in use">
</picture>

- **Right-click** the menu bar item to switch between battery level, watts, and a compact view with watts above memory in use.
- **Left-click** it for live details: the last 5 minutes, power flow, apps using significant energy, battery health, charger information (including its port and cable), CPU and GPU, memory and the apps using the most of it.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Screenshots/dropdown-dark.png">
  <img src="Screenshots/dropdown-light.png" width="712" alt="The Wattabyte dropdown, shown while charging and on battery">
</picture>

The images are rendered from sample data.

The app only goes online when you click "Check for updates", to ask GitHub for the latest version. It doesn't send what it reads anywhere. It isn't sandboxed, because it reads the power sensors directly, but it only reads them and doesn't need admin rights.

## Download

Needs a MacBook with macOS 27 or later.

1. Download `Wattabyte.zip` from the [latest release](https://github.com/damdeez/wattabyte/releases/latest).
2. Open the zip and drag Wattabyte to your Applications folder.
3. Open Wattabyte. It's notarized by Apple, so macOS only asks whether you want to open something from the internet.

Or with [Homebrew](https://brew.sh):

```sh
brew install --cask damdeez/tap/wattabyte
```

To look for a newer version, click "Check for updates" at the bottom of the dropdown. The app never checks by itself. If you installed it with Homebrew, update it with `brew upgrade --cask wattabyte`, then open it again.

## For AI agents

The app comes with a command that says whether now is a good time for heavy or long work:

```console
$ /Applications/Wattabyte.app/Contents/MacOS/Wattabyte check
Memory pressure is high, so run fewer things at once. Google Chrome uses the most, 25.9 GB.
```

It looks at memory pressure, CPU load, heat, disk space, the battery, whether the Mac may fall asleep, and whether the screen is locked. When nothing is in the way, it says "All good." It only reports, and never changes anything.

What it prints becomes part of the agent's conversation, which usually goes to an AI provider. That can include the name of the app using the most memory or CPU.

Agents won't know about it by themselves. For Claude Code, add this hook to `~/.claude/settings.json`. It checks before each of your messages and adds about a second. With `--quiet`, Claude only hears about it when something is wrong:

```json
{
  "hooks": {
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/Applications/Wattabyte.app/Contents/MacOS/Wattabyte check --quiet"
          }
        ]
      }
    ]
  }
}
```

For other agents, add a line to your `AGENTS.md`:

```markdown
Before a large build, a full test run or other long work, run `/Applications/Wattabyte.app/Contents/MacOS/Wattabyte check` and follow its advice.
```

To type just `wattabyte check` in a terminal, link it once. Homebrew already does this for you:

```sh
sudo mkdir -p /usr/local/bin
sudo ln -s /Applications/Wattabyte.app/Contents/MacOS/Wattabyte /usr/local/bin/wattabyte
```

## Build it yourself

Needs macOS 27 and Xcode 27.

```sh
./Scripts/install.sh CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM=
```

Builds the app, puts it in `/Applications` and opens it from there.

This signs the app for your Mac only, so no Apple account is needed. macOS then sees every build as a different app, and you may have to turn on "Open at login" again after an update. To avoid that, change the team under Signing & Capabilities in Xcode to your own, and run the script without the two settings.

## Structure

- `PowerKit/`: a Swift package that reads and models power and memory data. No UI. Test it with `swift test`.
- `Wattabyte/`: the app. AppKit for the menu bar item, SwiftUI for the dropdown.

[AGENTS.md](AGENTS.md) says where things are and what to watch out for. It's written for coding agents, but it works for people too.

## Where the numbers come from

Charge level, time remaining and charger details come from IOKit's public power source API. Battery health, cycle count, and the charger's port, profiles and cable come from the I/O Registry; the port entries are undocumented, so missing values are hidden.

App energy comes from the counters macOS keeps per process, averaged over the last minute. Helper processes count towards the app responsible for them, and command line tools towards the app they were started from. An app is listed from 1 W. System services can't be read without admin rights, so they're left out.

Memory in use is what Activity Monitor calls "Memory Used": app, wired and compressed memory, without cached files. The memory icon is filled when macOS reports high memory pressure, which says more about running short than the amount in use.

Memory per app is what Activity Monitor shows in its "Memory" column, with helper processes added to the app responsible for them, just like energy. That includes memory that was compressed or moved to swap, so the apps can add up to more than the memory in use.

CPU use is the share of all cores together, from the kernel's counters. "Busiest app" uses the same scale, while Activity Monitor counts 100% per core. GPU use is what the graphics driver reports, which Apple doesn't document.

Live watts come from the System Management Controller (SMC), because the public data only refreshes about once a minute. Apple doesn't document the SMC interface, so the app can't be sandboxed or sold on the Mac App Store, and it falls back to the slower data when a sensor is missing.

## Contributing

This is a personal project, kept small on purpose. Bug reports and small fixes are welcome, though I may not get to everything. For a new feature, open an issue first.

Changes to `main` go through a pull request. It needs passing tests and the maintainer's approval.

For a security problem, see [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE)
