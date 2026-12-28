# API

Owner of the public C++ surface in [`include/babypad.hpp`](../include/babypad.hpp).

Agents writing LED animations should edit [`src/demo.cpp`](../src/demo.cpp) and use this API. Do not talk to CoreMIDI or SysEx unless changing the unlocker itself.

## Device

```cpp
babypad::Device device;
device.open();
device.unlock();

babypad::Event event;
while (device.poll(event)) { ... }

const babypad::Pad &pad = device.pad(0);
device.setLed(0, {250, 40, 10});
device.tick();
device.close();  // restores original colors
```

## Pad state

Each pad keeps:

| Field | Meaning |
|-------|---------|
| `down` | currently held |
| `note` | last MIDI note |
| `channel` | 1-16 |
| `velocity` | last hit velocity |
| `pressure` | poly aftertouch, or channel pressure while held |

`device.channelPressure()` is the latest channel-pressure value.

## Events

`poll()` returns one event at a time:

| Type | Data |
|------|------|
| `Down` | pad, note, channel, velocity |
| `Up` | pad, note, channel |
| `Pressure` | pad, note, pressure |
| `ChannelPressure` | pressure |
| `ControlChange` | control, value, channel |

Pad index 0 is note 36, bottom-left. Index 15 is note 51, top-right.

## Demo

`src/demo.cpp` is the replaceable animation. It reads pad state and writes LEDs. The platform app in `src/app.mm` only opens the device, runs the demo, and shows status.
