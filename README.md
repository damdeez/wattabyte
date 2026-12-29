# Wattabyte ⚡️

A menu bar app for macOS 27 that shows how much power your MacBook is getting or using, and how much memory is in use.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Screenshots/menu-bar-dark.png">
  <img src="Screenshots/menu-bar-light.png" width="712" alt="Wattabyte in the menu bar: battery level, watts from the charger, and watts above memory in use">
</picture>

- **Right-click** the menu bar item to switch between battery level, watts, and a compact view with watts above memory in use.
- **Left-click** it for live details: the last 5 minutes, power flow, apps using significant energy, battery health, charger information (including its port and cable), memory and the apps using the most of it.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Screenshots/dropdown-dark.png">
  <img src="Screenshots/dropdown-light.png" width="712" alt="The Wattabyte dropdown, shown while charging and on battery">
</picture>

The images are rendered from sample data.

## Install

```sh
./Scripts/install.sh
```

Builds the app, puts it in `/Applications` and opens it from there.

The app is signed with an Apple Development certificate, so macOS recognizes it as the same app after every update. "Open at login" depends on that. To build it with another account, change the team under Signing & Capabilities in Xcode.

## Structure

- `PowerKit/`: a Swift package that reads and models power and memory data. No UI. Test it with `swift test`.
- `Wattabyte/`: the app. AppKit for the menu bar item, SwiftUI for the dropdown.

[AGENTS.md](AGENTS.md) says where things are and what to watch out for. It's written for coding agents, but it works for people too.

## Where the numbers come from

Charge level, time remaining and charger details come from IOKit's public power source API. Battery health, cycle count, and the charger's port, profiles and cable come from the I/O Registry; the port entries are undocumented, so missing values are hidden.

App energy comes from the counters macOS keeps per process, averaged over the last minute. Helper processes count towards the app responsible for them. An app is listed from 1 W. System services can't be read without admin rights, so they're left out.

Memory in use is what Activity Monitor calls "Memory Used": app, wired and compressed memory, without cached files. The memory icon is filled when macOS reports high memory pressure, which says more about running short than the amount in use.

Memory per app is what Activity Monitor shows in its "Memory" column, with helper processes added to the app responsible for them, just like energy. That includes memory that was compressed or moved to swap, so the apps can add up to more than the memory in use.

Live watts come from the System Management Controller (SMC), because the public data only refreshes about once a minute. Apple doesn't document the SMC interface, so the app can't be sandboxed or sold on the Mac App Store, and it falls back to the slower data when a sensor is missing.
