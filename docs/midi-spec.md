# MIDI spec

Owner of pad layout, notes, velocity, pressure, and other Master-port input.

## Target

| Field | Value |
|-------|-------|
| Devices | SINCO StarryPad Mini, SMC-PAD Pocket |
| Firmware seen | `STARRYPAD MINI_001` |
| Playing port | Master |
| Config / LED port | Private |
| Ableton | Still receives Master |
| Ableton LEDs | Unused |

## Grid

| Field | Value |
|-------|-------|
| Size | 4x4 / 16 pads |
| Pad 1 | bottom-left, note 36, index 0 |
| Pad 16 | top-right, note 51, index 15 |
| Other banks | notes fold with `(note - 36) % 16` |

## Press data

BabyPad keeps the latest state for every pad and also emits events.

| Input | MIDI | Stored as |
|-------|------|-----------|
| Hit | note-on | `down`, `velocity`, `note`, `channel` |
| Release | note-off or note-on velocity 0 | `down = false` |
| Pad pressure | poly aftertouch `0xA0` | `pressure` |
| Channel pressure | `0xD0` | `channelPressure`, also applied to held pads |
| Other controls | CC `0xB0` | event only |

`make dump` prints these events from the live pad.
