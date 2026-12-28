#pragma once

#include <cstdint>

namespace babypad {

constexpr int kPadCount = 16;

struct Rgb {
    uint8_t r = 0;
    uint8_t g = 0;
    uint8_t b = 0;
};

inline bool operator==(Rgb a, Rgb b) { return a.r == b.r && a.g == b.g && a.b == b.b; }
inline bool operator!=(Rgb a, Rgb b) { return !(a == b); }

struct Pad {
    bool down = false;
    uint8_t note = 0;
    uint8_t channel = 0;
    uint8_t velocity = 0;
    uint8_t pressure = 0;
};

enum class EventType {
    Down,
    Up,
    Pressure,
    ChannelPressure,
    ControlChange
};

struct Event {
    EventType type = EventType::Down;
    int pad = -1;
    uint8_t channel = 0;
    uint8_t note = 0;
    uint8_t velocity = 0;
    uint8_t pressure = 0;
    uint8_t control = 0;
    uint8_t value = 0;
};

int padIndexForNote(int note);
int padRow(int index);
int padCol(int index);

class Device {
public:
    Device();
    ~Device();

    Device(const Device &) = delete;
    Device &operator=(const Device &) = delete;

    bool open();
    bool unlock();
    void close();
    void tick();
    bool poll(Event &event);

    const Pad &pad(int index) const;
    uint8_t channelPressure() const;
    void setLed(int index, Rgb color);
    void fill(Rgb color);

    bool ready() const;
    const char *status() const;
    const char *firmware() const;

    struct Impl;

private:
    Impl *impl_;
};

}  // namespace babypad
