# Decisions

Append-only log of locked-in choices. Newest entries go at the bottom.

## 2026-12-27 — Harness bootstrapped

Harness bootstrapped from `~/VIBE TOOLS/harness-engineering`.
Scaffolding and routing only. App stack, pad map, and MIDI output target remain open.

## 2026-12-27 — Standalone C++ visual app

BabyPad is a native Mac C++ app, outside Ableton.
Looping visuals run in their own window and react to pad presses.
The SINCO pad keeps sending MIDI to Ableton. BabyPad listens; it does not steal the port.
Ableton LED feedback is unused. Pad lights stay with the hardware / BabyPad, not Live.

## 2026-12-27 — Master path confirmed

Matt confirmed BabyPad reads presses and Ableton still plays from Master.
Stock pad LEDs stay yellow and flash white on tap. Live SINCO outputs remain off.
Live capture in the BabyPad window: 5 hits, last note 43, velocity 102.

## 2026-12-27 — LED takeover, not a visualizer

Matt wants the physical SINCO LEDs to change and ripple on tap.
BabyPad is an LED takeover engine plus a small platform app.
The old on-screen pad grid is retired. Closing the app restores the pad colors.

## 2026-12-27 — Shareable LED unlocker

BabyPad is a small Mac unlocker plus a replaceable demo animation.
The public API exposes hit, release, velocity, poly pressure, channel pressure, and CC.
Friends with the same pad and a Mac should be able to build it and let an agent write new LED animations.
