#include "input.hpp"

namespace babypad {

int padIndexForNote(int note) {
    if (note < 0) return -1;
    if (note >= 36 && note <= 147) return (note - 36) % kPadCount;
    return note % kPadCount;
}

int padRow(int index) { return index / 4; }
int padCol(int index) { return index % 4; }

bool parseMidi(const uint8_t *data, int length, Event &event) {
    if (!data || length < 1) return false;
    const uint8_t status = data[0];
    if (status < 0x80 || status >= 0xF0) return false;

    const uint8_t type = status & 0xF0;
    event = Event{};
    event.channel = uint8_t((status & 0x0F) + 1);

    if ((type == 0x90 || type == 0x80) && length >= 3) {
        event.note = data[1];
        event.velocity = data[2];
        event.pad = padIndexForNote(event.note);
        event.type = (type == 0x90 && event.velocity > 0) ? EventType::Down : EventType::Up;
        return event.pad >= 0;
    }
    if (type == 0xA0 && length >= 3) {
        event.type = EventType::Pressure;
        event.note = data[1];
        event.pressure = data[2];
        event.pad = padIndexForNote(event.note);
        return event.pad >= 0;
    }
    if (type == 0xD0 && length >= 2) {
        event.type = EventType::ChannelPressure;
        event.pressure = data[1];
        return true;
    }
    if (type == 0xB0 && length >= 3) {
        event.type = EventType::ControlChange;
        event.control = data[1];
        event.value = data[2];
        return true;
    }
    return false;
}

bool inputSelfTest() {
    Event event;
    if (!parseMidi((const uint8_t *)"\x99\x24\x66", 3, event)) return false;
    if (event.type != EventType::Down || event.pad != 0 || event.velocity != 0x66 || event.channel != 10) return false;

    if (!parseMidi((const uint8_t *)"\x89\x24\x00", 3, event)) return false;
    if (event.type != EventType::Up || event.pad != 0) return false;

    if (!parseMidi((const uint8_t *)"\x99\x24\x00", 3, event)) return false;
    if (event.type != EventType::Up) return false;

    if (!parseMidi((const uint8_t *)"\xA9\x2B\x40", 3, event)) return false;
    if (event.type != EventType::Pressure || event.pad != 7 || event.pressure != 0x40) return false;

    if (!parseMidi((const uint8_t *)"\xD9\x55", 2, event)) return false;
    if (event.type != EventType::ChannelPressure || event.pressure != 0x55) return false;

    if (!parseMidi((const uint8_t *)"\xB0\x01\x7F", 3, event)) return false;
    if (event.type != EventType::ControlChange || event.control != 1 || event.value != 127) return false;

    if (padIndexForNote(51) != 15) return false;
    if (padIndexForNote(52) != 0) return false;
    return true;
}

}  // namespace babypad
