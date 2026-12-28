#pragma once

#include "babypad.hpp"

#include <cstdint>

namespace babypad {

bool parseMidi(const uint8_t *data, int length, Event &event);
bool inputSelfTest();

}  // namespace babypad
