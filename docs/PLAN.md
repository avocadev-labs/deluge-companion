# deluge-companion — Plan

_Last updated 2026-11-16. Tasks are tracked as GitHub issues; this file is the map, issues are the truth for status._

## Goal

A native macOS app (Swift/SwiftUI, CoreMIDI SysEx) that acts as an external display for the OLED
Synthstrom Deluge: live OLED mirroring first (read-only, no firmware change), later waveform,
playheads, sample markers and KIT row controls via a firmware port. Used by Dor and Alina on the desktop.

## Scope

**v1 must have (M1 + M2, no firmware change):** live OLED mirror; auto-connect and hot-plug
reconnect; connection status with frame rate and a Deluge port picker; crisp integer-scaled
pixels with an OLED tint; always-on-top toggle; copy/save the current screen as PNG; an
ad-hoc signed `.dmg` for Alina.

**Explicitly later / never:** Song and Arranger views, hi-res waveform and slicing (Phase 5,
re-planned after M5); sending button presses to the Deluge; reading sample files from the SD
card; the display-swap command `02 00 04` (never); any code or artwork from
`bribes-companion` (never: no licence).

## Key decisions

- Read-only SysEx mirror for v1 — the stock fork already streams OLED frames (Phase 0 verified on hw) — rejected: porting BRIBELUGE first.
- Delta stream (`02 00 03` once, then `02 00 02` keep-alive under 2 s) — the firmware stops sending 2 s after the last request — rejected: polling full frames.
- Settings in `UserDefaults` only (port, tint, always-on-top) — nothing else is stored — rejected: config file.
- Firmware work lives on a branch of `~/github/DelugeFirmware`, planned as gated milestones here; every flash needs explicit approval from Dor — rejected: separate fork plan.
- KIT controls display-first, `SET_PARAM` editing designed later — keeps the Deluge read-only through T5.3 — rejected: editing from day one.
- Distribution: ad-hoc signed `.app` in a `.dmg` — no Developer ID — rejected: notarised release.

## Milestones

### M1 — Walking skeleton: live mirror  (goal: open the app and see the Deluge screen update live)
| id | task | size | depends | acceptance |
|----|------|------|---------|------------|
| T1.1 → #1 | SysEx codec: 7-bit + RLE unpack and OLED frame parsing (full + delta) | M | — | tests decode recorded full and delta frames to the expected 768-byte image |
| T1.2 → #2 | CoreMIDI transport: find Deluge ports, send SysEx, reassemble incoming SysEx | M | — | with the Deluge plugged in, a ping gets its pong (logged); unplugged gives a clear "not found" |
| T1.3 → #3 | Mirror session: start delta stream, keep-alive, apply deltas to a framebuffer | M | T1.1, T1.2 | framebuffer stays identical to the Deluge screen while turning knobs for a minute |
| T1.4 → #4 | OLED view: render the 128×43 visible area and wire it into the window | S | T1.3 | the window shows the Deluge screen and follows it live |

### M2 — v1: polished mirror  (goal: a mirror you would leave open all session, and a .dmg for Alina)
| id | task | size | depends | acceptance |
|----|------|------|---------|------------|
| T2.1 → #5 | Auto-connect, hot-plug reconnect and status badge with frame rate | M | T1.4 | unplug and replug the Deluge: the badge goes red then green and the picture resumes without relaunch |
| T2.2 → #6 | Deluge port picker, remembered between launches | S | T2.1 | choosing Port 2 survives a relaunch and the mirror still works |
| T2.3 → #7 | OLED look: tinted glow, crisp integer scaling, window snaps to whole steps | S | T1.4 | at every window size pixels stay square and sharp; the tint matches the agreed look |
| T2.4 → #8 | Always-on-top toggle and screenshot (⌘C copy, ⌘S save PNG) | S | T1.4 | the window floats over Live when toggled; ⌘C pastes the current screen into Preview |
| T2.5 → #9 | App icon and `.dmg` packaging script for Alina | S | T2.1 | `./package.sh` produces a `.dmg` that installs and runs on Alina's Mac |

### M3 — Waveform + playheads (firmware, gated)  (goal: see the selected sample's waveform and playheads live)
| id | task | size | depends | acceptance |
|----|------|------|---------|------------|
| T3.1 → #10 | Firmware: port the read-only waveform (0x48) and playhead (0x49) block into a fork branch; build a .bin, no flash | L | — | the fork branch builds; the diff touches only the ported block; the .bin is in the fork's build output |
| T3.2 → #11 | Hardware gate: flash after Dor's OK and verify 0x48/0x49 with a probe | S | T3.1 | Dor approves the flash; the probe receives a 192-column waveform and playhead messages |
| T3.3 → #12 | App: decode 0x48/0x49 and draw the waveform with moving playheads | M | T3.2, T2.1 | playing a sample on the Deluge shows its waveform with playheads moving in time |

### M4 — Sample markers (firmware, gated)  (goal: drag Start/Loop/End from the Mac)
| id | task | size | depends | acceptance |
|----|------|------|---------|------------|
| T4.1 → #13 | Firmware: marker state message + marker-move command while the marker editor is open; flash only after Dor's OK | M | T3.2 | the probe sees marker positions; a move command moves the marker on the Deluge |
| T4.2 → #14 | App: draggable Start/Loop/End markers on the waveform | M | T4.1, T3.3 | dragging a marker on the Mac moves it on the Deluge; outside the marker editor markers are read-only |

### M5 — KIT row controls (firmware, gated)  (goal: see, then edit, KIT rows from the Mac)
| id | task | size | depends | acceptance |
|----|------|------|---------|------------|
| T5.1 → #15 | Research: how the fork's drum engines store parameters; propose the KIT row message and `SET_PARAM` design (docs only) | S | — | a `docs/` design note reviewed and approved by Dor |
| T5.2 → #16 | Firmware: KIT row state message (display only); flash only after Dor's OK | M | T5.1, T3.2 | the probe receives row names and parameter values for the open KIT |
| T5.3 → #17 | App: KIT row panel, display only | M | T5.2, T2.1 | the panel lists the open KIT's rows and follows changes made on the Deluge |
| T5.4 → #18 | Firmware + app: `SET_PARAM` editing for KIT rows | L | T5.3 | turning a control on the Mac changes the sound on the Deluge and the Deluge display agrees |
