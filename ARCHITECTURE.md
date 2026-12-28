# Architecture

BabyPad is a small LED unlocker. The engine opens the pad, unlocks LED writes, exposes press data, and restores colors on quit. The platform app runs one replaceable demo animation.

## Signal path

```text
Master  -> input parser -> pad state + events -> demo
Private -> unlock / RGB writes -> physical LEDs
Master notes still reach Ableton
```

## Module boundaries

### Public API

`include/babypad.hpp` is the only surface animations should use.

### Device

Port open, session unlock, LED writes, restore, event queue.

Owner: `src/device.mm`

### Input

MIDI bytes to `Down`, `Up`, `Pressure`, `ChannelPressure`, `ControlChange`.

Owner: `src/input.cpp`

### Demo

Replaceable LED animation.

Owner: `src/demo.cpp`

### Platform app

Tiny status window and run loop.

Owner: `src/app.mm`

### Verification

`make test` checks codec, MIDI parsing, and demo math.

Owner: `Makefile`

## Ownership

API rules live in [`docs/api.md`](docs/api.md). LED session rules live in [`docs/led-spec.md`](docs/led-spec.md). MIDI notes live in [`docs/midi-spec.md`](docs/midi-spec.md).
