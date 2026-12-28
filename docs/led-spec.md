# LED spec

Owner of pad LED takeover, color addresses, session unlock, and restore.

## Ports

| Field | Value |
|-------|-------|
| Hit input | `SINCO STARRYPAD MINI-Master` |
| LED / config | `SINCO STARRYPAD MINI-Private` |
| Ableton | Still listens to Master |
| Ableton LEDs | Unused |

## Session

1. Query name on Private (`0x11`).
2. Read the 12-byte global block, region 4.
3. Dump 11724 bytes of region 5.
4. Keep the session alive by reading the global block about 3 times a second.
5. Write RGB with command `0x22`, flash type 5, 3 data bytes.
6. On quit, write the original RGB values back.

The pad ignores a one-shot color write. The dump is the unlock.

## Layout

| Field | Value |
|-------|-------|
| Firmware seen | `STARRYPAD MINI_001` |
| Presets | 4 × 2931 bytes |
| Pad record | `09 <note> 00 7F R G B FF` |
| Record stride | 26 bytes |
| Drum notes | 36-51 |
| Stock idle color | `FA FA 00` yellow |
| Current preset | Global block byte 10 |

## Demo look

The default demo loops dim cyan/blue, flashes on hit, ripples to neighbors, and brightens with pressure. Replace `src/demo.cpp` to change the animation.
