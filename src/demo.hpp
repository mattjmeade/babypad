#pragma once

#include "babypad.hpp"

namespace babypad {

void demoReset();
void demoEvent(Device &device, const Event &event);
void demoTick(Device &device, float dt);
bool demoSelfTest();

}  // namespace babypad
