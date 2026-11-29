# Decisions

One line per decision, newest first: `YYYY-MM-DD — decision — why`. Append when a choice
would otherwise be re-litigated in a future session.

- 2026-11-16 — Project bootstrapped with `/start-project` (Swift + SwiftUI + CoreMIDI, swiftc build.sh, swift format, plain-executable tests) — team standard.
- 2026-11-16 — Build with swiftc via build.sh, not SwiftPM/Xcode — Mac has Command Line Tools only; same pattern as InstantWaveTrim.
- 2026-11-16 — Phase 0 passed on hardware: ping on all 3 ports, identity fw 1.3.0, full RLE OLED frame (355 B → 768 B) — Phase 1 mirror needs no firmware change.
- 2026-11-16 — KIT row controls start display-only; editing (SET_PARAM) is later firmware work — keeps Phase 1–4 read-only on the Deluge.
- 2026-11-16 — No code or artwork from bribes-companion — repo has no licence.
- 2026-11-16 — v1 = polished read-only mirror (M1+M2); firmware phases are gated milestones M3–M5, each flash needs Dor's OK — keeps v1 risk-free on hardware.
- 2026-11-16 — Mirror uses the delta stream with a <2 s keep-alive — firmware stops streaming 2 s after the last request.
- 2026-11-16 — Settings in UserDefaults only; distribution = ad-hoc signed .dmg — single-user desktop app, no Developer ID.
