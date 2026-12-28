#include "demo.hpp"

#include <algorithm>
#include <cmath>

namespace babypad {

static float gTime = 0;
static float gEnergy[kPadCount];

void demoReset() {
    gTime = 0;
    for (int i = 0; i < kPadCount; ++i) gEnergy[i] = 0;
}

void demoEvent(Device &device, const Event &event) {
    (void)device;
    if (event.pad < 0 || event.pad >= kPadCount) return;
    if (event.type == EventType::Down) {
        gEnergy[event.pad] = 1.0f;
        const int row = padRow(event.pad);
        const int col = padCol(event.pad);
        for (int i = 0; i < kPadCount; ++i) {
            const int dist = std::abs(padRow(i) - row) + std::abs(padCol(i) - col);
            if (dist == 1) gEnergy[i] = std::max(gEnergy[i], 0.70f);
            if (dist == 2) gEnergy[i] = std::max(gEnergy[i], 0.35f);
        }
    }
    if (event.type == EventType::Pressure) {
        gEnergy[event.pad] = std::max(gEnergy[event.pad], event.pressure / 127.0f);
    }
}

void demoTick(Device &device, float dt) {
    gTime += dt;
    const uint8_t channelPressure = device.channelPressure();
    for (int i = 0; i < kPadCount; ++i) {
        gEnergy[i] = std::max(0.0f, gEnergy[i] - dt * 1.6f);
        const Pad &pad = device.pad(i);
        const float press = std::max(pad.pressure, channelPressure) / 127.0f;
        const float heat = std::max(gEnergy[i], pad.down ? 0.35f + pad.velocity / 255.0f : 0.0f);
        const float loop = 0.5f + 0.5f * std::sin(gTime * 1.6f + i * 0.55f);
        Rgb color;
        color.r = uint8_t(std::clamp(10.0f + 20.0f * loop + heat * 230.0f + press * 80.0f, 0.0f, 250.0f));
        color.g = uint8_t(std::clamp(24.0f + 70.0f * (1.0f - loop) + heat * 210.0f + press * 40.0f, 0.0f, 250.0f));
        color.b = uint8_t(std::clamp(40.0f + 90.0f * loop + heat * 170.0f, 0.0f, 250.0f));
        device.setLed(i, color);
    }
}

bool demoSelfTest() {
    demoReset();
    if (gEnergy[0] != 0) return false;
    Event hit;
    hit.type = EventType::Down;
    hit.pad = 0;
    hit.velocity = 120;
    Device device;
    demoEvent(device, hit);
    return gEnergy[0] > 0.9f && gEnergy[1] > 0.6f;
}

}  // namespace babypad
