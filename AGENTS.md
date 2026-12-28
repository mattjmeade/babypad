# BabyPad

BabyPad is a Mac LED unlocker for the SINCO StarryPad Mini / SMC-PAD Pocket.
It exposes press data and lets an animation paint the physical pads. MIDI still goes to Ableton.

Read this file first. Then open only the document that owns the task.

## Start here

- Humans: [`README.md`](README.md)
- Animation API: [`docs/api.md`](docs/api.md)
- LED session: [`docs/led-spec.md`](docs/led-spec.md)
- MIDI facts: [`docs/midi-spec.md`](docs/midi-spec.md)
- Locked choices: [`docs/decisions.md`](docs/decisions.md)

## Routing

| Need | Open |
|------|------|
| Overview and quick start | [`README.md`](README.md) |
| Signal path and module boundaries | [`ARCHITECTURE.md`](ARCHITECTURE.md) |
| Public C++ API and demo contract | [`docs/api.md`](docs/api.md) |
| LED unlock, addresses, restore | [`docs/led-spec.md`](docs/led-spec.md) |
| Notes, velocity, pressure | [`docs/midi-spec.md`](docs/midi-spec.md) |
| Append-only locked-in choices | [`docs/decisions.md`](docs/decisions.md) |

To change lights, edit [`src/demo.cpp`](src/demo.cpp). Do not add a screen visualizer.

## Hard rules

- Keep `AGENTS.md` at 100 lines or fewer.
- Put specs in `docs/`, not in `AGENTS.md`.
- Never delete, rename, move, or edit `.stfolder`.
- Verify with `make test` and `make` before claiming it works.
- Listen to Master. Write LEDs on Private. Do not steal MIDI from Ableton.
- Restore original pad colors on quit.
- Keep the public API in `include/babypad.hpp` small and stable.

## Working loop

1. Read the relevant doc first.
2. Make the smallest clean change.
3. Run `make test` and `make`.
4. Update the single owning doc if a contract changed.

## Machines

- Coding can run on the Mac Mini. The pad and the app run on the MacBook Pro.
- Same path on both Macs: `~/BABYPAD`.
