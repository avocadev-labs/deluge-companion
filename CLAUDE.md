# CLAUDE.md — deluge-companion

Native macOS app that acts as an external display for the OLED Synthstrom Deluge over USB MIDI
SysEx: live OLED mirroring first (read-only, no firmware change), later waveform, playheads,
sample markers and KIT row controls through a port into the Deluge firmware fork. Stack: Swift 5
mode + SwiftUI/AppKit + CoreMIDI, built with `swiftc` via `build.sh` (Command Line Tools only),
`swift format` for format/lint, plain-executable tests.

Team rules (clean code, structure, token efficiency, git workflow) come from the global
`CLAUDE.md`; this file only adds what is specific to this project. Keep it under ~120 lines.

## Commands (quiet variants — always use these)

| Task | Command |
|---|---|
| All CI checks | `./check.sh 2>&1 \| grep -E 'warning\|error\|FAIL\|checks passed'` |
| Build app | `./build.sh 2>&1 \| grep -E 'error\|warning\|built'` |
| Build + tests | `./build.sh --test 2>&1 \| grep -E 'FAIL\|checks passed\|error'` |
| Lint only | `swift format lint --strict --recursive Sources Tests Package.swift 2>&1 \| head -20` |
| Format in place | `swift format --in-place --recursive Sources Tests Package.swift` |
| Install | `./build.sh --install` |
| Run | `open "build/Deluge Companion.app"` |

## Architecture (one line)

CoreMIDI SysEx in/out (`Core/`, no UI imports, fully testable) → decoded frames/state →
SwiftUI views (`UI/`); `main.swift` only boots the app.

## Where things live

```
Sources/DelugeCompanion/
  main.swift        # bootstrap only
  Core/             # protocol, decoding, MIDI transport, Config (constants)
  UI/               # AppDelegate + SwiftUI views
Tests/DelugeCompanionTests/main.swift   # test runner over Core
Resources/Info.plist
build.sh  check.sh  Package.swift (Xcode convenience only)
docs/PLAN.md  docs/DECISIONS.md
```

## Conventions specific to this project

- Compile with `swiftc` against the macOS 26.5 SDK, target macos14, `-warnings-as-errors`.
  `Package.swift` exists only so the folder opens in Xcode; `build.sh` ignores it.
- `Core/` must not import AppKit or SwiftUI: the test runner links Core alone.
- Tests: add `check(condition, "message")` calls in `Tests/DelugeCompanionTests/main.swift`
  (XCTest needs Xcode). SysEx fixtures live in `Tests/DelugeCompanionTests/Fixtures/*.syx`
  (raw messages recorded from the Deluge or packed with the firmware's own `pack.c`); the
  header comment in `OledMessageTests.swift` says which is which.
- Protocol constants live in `Core/Config.swift`. Byte formats are defined by the firmware
  fork `~/github/DelugeFirmware` (`src/deluge/hid/hid_sysex.cpp`, `src/deluge/util/pack.c`);
  cite the file when porting a decoder.
- Letter shortcuts use physical key codes (the user's layout is often Hebrew).

## Hardware safety (non-negotiable)

- Never send the display-swap command `F0 00 21 7B 01 02 00 04 F7`: on an OLED Deluge it
  switches to emulated 7-segment until a power cycle.
- Never flash or modify Deluge firmware without explicit approval. Phase 1 is read-only.
- No code or artwork from `thisisbribery/bribes-companion` (no licence). The BRIBELUGE
  firmware is GPL-3.0 and may be ported into the fork, not into this app.
- One mirror client at a time: do not run DEx or the BRIBELUGE web page alongside.

## Workflow

- Plan and task list: `docs/PLAN.md` (milestones → tasks; one task = one GitHub issue = one PR).
- Decisions worth remembering: `docs/DECISIONS.md` (one line each, newest first).
- Next piece of work: `/next-task`. Review feedback: `/resolve-review`.

## Gotchas

- The macOS 27 SDK needs Xcode's SwiftUI macro plugin; `build.sh` picks 26.5/26/15.2 from
  Command Line Tools and falls back to `xcrun --show-sdk-path` (CI).
- `@main` does not work without a nib under plain `swiftc`; keep the boot in `main.swift`.
- The Deluge answers SysEx on all three ports (Deluge Port 1/2/3); fw reports 1.3.0 via the
  universal identity request (verified 2026-11-16).
- The OLED framebuffer is 128×48 in 8-row pages (bit 0 = top row of the page); the top 5 rows
  are off-panel.
