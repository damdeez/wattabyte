# Wattz ⚡️

A menu bar app for macOS 27 that shows how much power your MacBook is getting or using.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Screenshots/menu-bar-dark.png">
  <img src="Screenshots/menu-bar-light.png" width="712" alt="Wattz in the menu bar: watts from the charger, watts used on battery, and battery level">
</picture>

- **Right-click** the menu bar item to switch between battery level and watts.
- **Left-click** it for live details: the last 5 minutes, power flow, apps using significant energy, battery health and charger information, including its port and cable.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Screenshots/dropdown-dark.png">
  <img src="Screenshots/dropdown-light.png" width="712" alt="The Wattz dropdown, shown while charging and on battery">
</picture>

The images are rendered from sample data.

## Install

```sh
./Scripts/install.sh
```

Builds the app, puts it in `/Applications` and opens it from there.

The app is signed with an Apple Development certificate, so macOS recognizes it as the same app after every update. "Open at login" depends on that. To build it with another account, change the team under Signing & Capabilities in Xcode.

## Structure

- `PowerKit/`: a Swift package that reads and models power data. No UI. Test it with `swift test`.
- `Wattz/`: the app. AppKit for the menu bar item, SwiftUI for the dropdown.

[AGENTS.md](AGENTS.md) says where things are and what to watch out for. It's written for coding agents, but it works for people too.

## Where the numbers come from

Charge level, time remaining and charger details come from IOKit's public power source API. Battery health, cycle count, and the charger's port, profiles and cable come from the I/O Registry; the port entries are undocumented, so missing values are hidden.

App energy comes from the counters macOS keeps per process, averaged over the last minute. Helper processes count towards the app responsible for them. An app is listed from 1 W. System services can't be read without admin rights, so they're left out.

Live watts come from the System Management Controller (SMC), because the public data only refreshes about once a minute. Apple doesn't document the SMC interface, so the app can't be sandboxed or sold on the Mac App Store, and it falls back to the slower data when a sensor is missing.
