# Deluge Companion

Native macOS external display for the OLED Synthstrom Deluge over USB MIDI SysEx. Phase 1 mirrors
the OLED live, read-only, with no firmware change. Waveform, playheads, sample markers and KIT
row controls follow once they are ported into the firmware fork.

## Run

Needs macOS 14+ and the Xcode Command Line Tools. No Xcode required.

```sh
./check.sh                       # lint + build + tests (what CI runs)
./build.sh                       # builds "build/Deluge Companion.app"
open "build/Deluge Companion.app"
./build.sh --install             # copy to /Applications
```

Connect the Deluge over USB and close any other mirror client (DEx, the BRIBELUGE web page).

Plan and tasks: [docs/PLAN.md](docs/PLAN.md). Decisions: [docs/DECISIONS.md](docs/DECISIONS.md).
