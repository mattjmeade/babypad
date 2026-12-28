#pragma once

#include <cstdint>
#include <vector>

std::vector<uint8_t> sincoPack7(const std::vector<uint8_t> &logical);
std::vector<uint8_t> sincoUnpack7(const std::vector<uint8_t> &sysex);
std::vector<uint8_t> sincoPacket(uint8_t cmd, const std::vector<uint8_t> &payload);
bool sincoParse(const std::vector<uint8_t> &logical, uint8_t &cmd, std::vector<uint8_t> &payload);
bool sincoSelfTest();
