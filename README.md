# nox

Named for the Roman goddess of night.

Switches a Mac between two modes at set times. Written in Faber.

| Mode | Appearance | Color filters | Default start |
| --- | --- | --- | --- |
| Day | Light | Off | 07:00 |
| Night | Dark | On | 19:00 |

Nothing stays running for the schedule: launchd starts the program at the two
times and at login, it switches to the mode that applies, and exits. A time
missed while the Mac slept runs on wake.

## Setup

1. Choose the filter you want in System Settings › Accessibility › Display ›
   Color filters.
2. Run `./scripts/install.sh`. It needs the Xcode command line tools.

Faber can't call macOS functions directly, so
`helper/nox-helper.swift` switches appearance and filters. It uses
private Apple functions, so a macOS update may break it.

## Commands

The program is installed at
`~/Library/Application Support/nox/bin/nox`.

| Command | What it does |
| --- | --- |
| `status` | Show the times and the mode that applies now |
| `set 19:00 07:00` | Set the Night and Day times; reschedules if installed |
| `times` | Print the Night and Day times |
| `apply` | Switch to the mode that applies now |
| `install` | Schedule the launchd job |
| `uninstall` | Remove the schedule |

Errors go to `~/Library/Logs/nox.log`.

## Menu bar item

```bash
./menubar/build.sh && open -a Nox
```

Switch to Day or Night by hand, and set when each starts with the time fields
in the menu. A new time is saved as you change it.
**Run on schedule** turns the automatic switching on and off; turning it on
also switches to the mode that applies now. The menu is a small
Swift app (`menubar/Sources`) that runs the Faber program and the helper. Quit
it from its own menu.

The build puts it in `/Applications`. Turn on **Start at login** in the menu
to have it come back after a restart.
