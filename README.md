# Aidente

Aidente is an independent, open-source macOS menu bar app for Apple Silicon
MacBooks. It monitors battery and power data and can manage low-level charging
controls through an explicitly approved privileged helper.

Version 6.0.1 adds secure background updates from the official GitHub Releases
page. Aidente checks stable releases after launch and every six hours, verifies
the GitHub SHA-256 digest, app signature, bundle identity, version, and arm64
architecture, then replaces the installed app through a rollback-capable helper.

This project does not contain AlDente Pro code, assets, activation logic, or
modified binaries. It implements similar battery-care workflows from public
behavior descriptions and GPL-compatible open-source foundations.

## Version 6.2 (Build 22)

- Adds [native charging on macOS 27](#native-charging-on-macos-27) on models
  without direct charging registers. Lowering a limit on AC requests a hold
  at the current level without deliberately draining the battery.
- Distinguishes current charge, the saved limit and temporary system holds in
  the dashboard. The dashboard now respects the display choices in Settings.
- Reduces glow and border contrast while retaining the existing materials,
  power-flow diagram and blue-green limit control. Clarifies Chinese and
  English descriptions and unavailable actions.
- Charge limits can be adjusted in 1% steps from 10% to 100% in the
  dashboard, charging settings, and new scheduled tasks. An explicit
  discharge target still has a minimum of 20%.

See [6.2 release notes](BuildSupport/release-notes-6.2.md) for installation,
compatibility and verification details.

## Version 6.1 (Build 21)

The menu-bar battery is horizontal with left-to-right fill. Dark digits and
charging marks retain one
color across the state-colored charge and pale gray-blue empty track. The item
uses 20 points without digits and 26 points with digits inside, including one
point of padding on each side. Combined power readouts still fit their wattage
text. Light/dark rendering includes empty, half-full and full batteries, low
power mode, disabled state colors, and three-digit wattages.

- Firmware holds use the unrounded hardware capacity and round up once when
  writing the whole-percent boundary. This fixes fractional capacity above the
  old rounded-down boundary switching an attached MacBook to battery power.
  Holding above a newly lowered target does not deliberately discharge toward
  that target. Normal charging still stops at the configured limit.
- Both held endpoints remain fixed across polling and charge-limit edits until
  charging resumes or power is disconnected. Awake and sleep holds are stored
  separately so a temporary sleep boundary cannot replace the awake interval.
- Paused charging is verified with three fresh power samples and rechecked
  every eight seconds. Sustained charging or discharging reports a control
  failure; an accepted register write alone no longer confirms a successful hold.
- Firmware interval diagnostics include raw capacity, applied endpoints,
  activation and sleep state. Explicit discharge remains a separate user action.

Short observations on the affected machine showed zero battery power while
the adapter supplied the system, including limit changes and sleep/wake
transitions. Sustained sleep, full charge cycles and other firmware remain
unverified. See [6.1 release notes](BuildSupport/release-notes-6.1.md).

## Version 6.0.2 (Build 20)

- Narrow vertical menu-bar battery with bottom-up fill. Icon-only menu width
  decreases from 33 to 19 points, or from 37 to 25 points with the percentage
  inside. Combined battery/power mode sizes the item to the actual wattage text.
- Charging and adapter control are one serialized, verified transaction. Holding
  a charge limit requests that the adapter remain connected; firmware may still
  draw battery power above the ceiling. Normal mode resumes 2 percentage
  points below the limit; sailing mode retains its configured range.
- Automatic discharge defaults to off. Explicitly saved preferences are preserved.
  When enabled, it starts on power connection or a limit change only if more than
  1 point above the limit, and does not restart for normal charging overshoot.
- The privileged helper acknowledges system sleep after applying/readback of the
  sleep policy, including when unplugged before sleep. Wake keeps the hold until
  the app sends a fresh policy. A low-frequency watchdog repairs register drift
  while the daemon is able to run; it does not poll during deep sleep.
- Charging control uses an explicitly authorized local LaunchDaemon with pinned
  client/helper identities. Updated app/helper binaries require renewed
  administrator authorization. Background polling never prompts for a password.
  Wake re-probes hardware capabilities and XPC failures no longer leave capability
  loading hung.
- Capability-based selection of old `CH0B/CH0C`, `CHTE`, and new firmware-managed
  `bfF0/bfD0/bfE0` controls (not selection by macOS version number). The firmware
  interval is applied proactively while charging. A hold uses the configured
  ceiling or captures the current raw capacity if it is lower, without chasing
  subsequent drops. New firmware may run from battery above that ceiling;
  adapter-only power is not guaranteed. The original interval is saved and
  restored when management is disabled. Failed writes are read back and rolled
  back rather than reported as success.
- Diagnostics include requested/applied adapter and charging state, plus power
  event and hardware-key logs.

Firmware-specific sleep persistence
must still be checked on affected machines; this is not a blanket compatibility
claim for all macOS 26/27 firmware.

## Native charging on macOS 27

When direct charge registers are inaccessible on macOS 27, the existing
privileged helper requests a single macOS charge limit through PowerUI.
Settings, dashboard and CLI use the macOS percentage and accept 10–100%
in 1% steps. Choosing 100% releases the limit. The system decides when
to recharge and may occasionally charge fully for calibration.

Lowering the target while plugged in requests a temporary hold at the current
level. The saved limit remains available for the next charge. Manual pause,
thermal protection and sleep pause also request native holds. Selecting
Discharge explicitly allows macOS to drain toward a lower target. The custom
sailing interval, automatic discharge and automatic calibration are unavailable
in native mode. Other hardware with usable direct controls retains its own policy.

The daemon snapshots the two original limit settings before first use, checks
the target reported by PowerUI and its live registration in pmset, and
restores the snapshot when management is disabled. The app also checks
fresh adapter and battery power before confirming an AC hold. The private
interface may change in future system updates. Native control errors are
reported without switching to the adapter cycling strategy.

The built-in macOS slider offers 80–100%. Exact targets on macOS 27 use
the PowerUI preference and notification mechanism described by
[batt](https://github.com/charlie0129/batt/pull/166). No restart of powerd
or alteration of system protections is required. The previous AC cycling
fallback remains restricted to earlier systems with only an adapter switch.

The compatibility update also reads raw capacities from nested BatteryData,
distinguishes a physical cable from a software adapter cut using signed AC-W
port data, and decodes nested pack temperatures in centi-Celsius. The legacy
top-level temperature path retains its decikelvin conversion.

## Requirements

- Apple Silicon MacBook
- macOS 14 or later
- Administrator approval for charge-control features

Monitoring works without the privileged helper. Unsupported controls are
disabled rather than forced.

## Features

Available controls depend on the charging mode and hardware.

- Configurable charge limit
- Sailing range to avoid micro-charging
- Automatic or one-time discharge
- Top Up to 100%
- Persistent multi-stage calibration:
  - charge to 100%
  - discharge to the configured low level
  - recharge to 100%
  - hold at full charge
  - restore the saved charge limit
- Heat protection with five-minute hysteresis
- Hardware and macOS battery percentages
- One-decimal battery-health estimate based on full versus design capacity
- Design, current, and estimated full-charge capacity in mAh
- Long-term capacity history from first run onward with one point per day
- 30-day, one-year, and all-time capacity-history chart ranges
- Battery health, cycle count, temperature, voltage, current, and power
- Power-flow visualization
- Live adapter and battery voltage/current readings inside the power-flow nodes
- Compact active charger protocol/voltage/current/wattage display in the charge-limit card
- Direct dashboard toggles for heat protection, sleep pause, and sailing
- MagSafe LED states when supported
- Pause charging while sleeping
- Optional charging-state preservation after the app quits
- Prevent sleep until the charge limit is reached
- Scheduled charge limits, Top Up, calibration, pause, and discharge tasks
- Login launch and customizable menu-bar/dashboard display
- Follow-system language mode plus instant Chinese/English switching
- Optional Liquid Glass appearance that adapts to macOS 26/27 system materials
  and falls back to a compatible translucent effect on older macOS versions
- Unicode-safe live energy app names sourced from macOS application metadata
- Apple Shortcuts-compatible URL actions
- Opt-in issue recording with a copyable support ID
- One-click, locally generated diagnostic ZIP with privacy redaction
- Optional crash-report collection and opt-in energy-app names
- Bundled on-demand CLI with no additional resident process
- Standalone dashboard on app reopen when the menu bar icon is hidden
- Automatic and manual update checks against official stable GitHub Releases
- One-click background download, verification, installation, and relaunch
- Rollback to the previous app when replacement or relaunch fails

## Install

Users upgrading from 6.0 must install 6.0.1 manually once because 6.0 did not
yet contain the updater. Updates after 6.0.1 can be completed inside Aidente.

Drag `Aidente.app` to `/Applications`, open it, then enable charge management in
Settings → Charging, then authorize the administrator installation. After updating
to 6.2, click Repair Control Service to authorize the new app/helper identity.
See [administrator installation notes](administrator-install-notes.md).

The distributed local build is ad-hoc signed, not Apple-notarized. If Finder
blocks the first launch, right-click the app and choose Open.

## Shortcuts URLs

Use Shortcuts → Open URLs with one of these actions. Calibration requires
direct charging control. The app lists applicable URLs in Schedules.

```text
aidente://set-limit?value=80
aidente://top-up
aidente://calibrate
aidente://pause
aidente://discharge?value=70
aidente://resume
```

## Diagnostics and CLI

Open Settings → Diagnostics to start an issue-recording session or export a
diagnostic ZIP. The default package excludes energy-app names and intentionally
does not collect account names, serial numbers, or network configuration.

The optional CLI is bundled at:

```text
/Applications/Aidente.app/Contents/Resources/aidente
```

It can show status or trigger the same URL-based actions as the graphical app:

```text
aidente status
aidente limit 80
aidente pause
aidente resume
aidente dashboard
aidente diagnostics
```

## Build from source

The repository includes fixed copies of its open-source dependencies so it can
build without downloading packages:

```text
chmod +x BuildSupport/build_app.sh
BuildSupport/build_app.sh
```

The output is `Dist/Aidente.app`.

Run `zsh BuildSupport/test_charging.sh` after building for hardware-free charging
policy and ordered-write regression tests. Render the production icon at 3x with
`Dist/Aidente.app/Contents/MacOS/Aidente --render-status-icons=/tmp/Aidente-icons.png`.

## Safety and uninstall

Before uninstalling, turn off Manage Charging in Settings → Charging. This
unregisters the privileged helper and restores the default charge, adapter, and
MagSafe LED states.

Low-level SMC controls are private interfaces and may change in future macOS
versions. Use at your own risk and keep a charger available during calibration.

## License and attribution

Aidente is licensed under GPL-3.0 because it is based on the GPL-3.0 Stasis
project. See `LICENSE` and `THIRD_PARTY_NOTICES.md`.

AlDente is a trademark of its respective owner. Aidente is independent and is
not affiliated with, endorsed by, or distributed by AppHouseKitchen.
