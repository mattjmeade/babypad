# BabyPad

A small Mac LED unlocker for the SINCO StarryPad Mini and the same SMC-PAD Pocket hardware.

It opens the pad, unlocks LED writes, exposes press data, and restores the original colors when you quit. Ableton can keep listening to Master.

Agents start at [`AGENTS.md`](AGENTS.md). Animation work starts at [`docs/api.md`](docs/api.md).

## Requirements

- macOS
- Xcode Command Line Tools (`clang++`)
- The pad plugged in over USB

## Run

```bash
make test
make run
```

Close the BabyPad window to restore the pad colors.

Print live press data:

```bash
make dump
```

## Write an animation

Edit [`src/demo.cpp`](src/demo.cpp). Read `device.pad(i)` and `device.poll(event)`, then call `device.setLed(i, color)`.

## Docs

- API: [`docs/api.md`](docs/api.md)
- LED session: [`docs/led-spec.md`](docs/led-spec.md)
- MIDI: [`docs/midi-spec.md`](docs/midi-spec.md)
