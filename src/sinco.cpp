#include "sinco.hpp"

std::vector<uint8_t> sincoPack7(const std::vector<uint8_t> &logical) {
    std::vector<uint8_t> out;
    out.push_back(0xF0);
    int acc = 0;
    int bits = 0;
    for (uint8_t byte : logical) {
        acc |= int(byte) << bits;
        bits += 8;
        while (bits >= 7) {
            out.push_back(uint8_t(acc & 0x7F));
            acc >>= 7;
            bits -= 7;
        }
    }
    if (bits > 0) {
        out.push_back(uint8_t(acc & 0x7F));
    }
    out.push_back(0xF7);
    return out;
}

std::vector<uint8_t> sincoUnpack7(const std::vector<uint8_t> &sysex) {
    size_t start = 0;
    size_t end = sysex.size();
    if (!sysex.empty() && sysex.front() == 0xF0) start = 1;
    if (end > start && sysex.back() == 0xF7) end -= 1;
    std::vector<uint8_t> out;
    int acc = 0;
    int bits = 0;
    for (size_t i = start; i < end; ++i) {
        acc |= int(sysex[i] & 0x7F) << bits;
        bits += 7;
        while (bits >= 8) {
            out.push_back(uint8_t(acc & 0xFF));
            acc >>= 8;
            bits -= 8;
        }
    }
    return out;
}

std::vector<uint8_t> sincoPacket(uint8_t cmd, const std::vector<uint8_t> &payload) {
    std::vector<uint8_t> packet = {0x00, 0x59, cmd,
                                   uint8_t(payload.size() & 0xFF),
                                   uint8_t((payload.size() >> 8) & 0xFF),
                                   uint8_t((payload.size() >> 16) & 0xFF)};
    packet.insert(packet.end(), payload.begin(), payload.end());
    int sum = 0;
    for (uint8_t byte : payload) sum += byte;
    packet.push_back(uint8_t(~sum));
    return packet;
}

bool sincoParse(const std::vector<uint8_t> &logical, uint8_t &cmd, std::vector<uint8_t> &payload) {
    if (logical.size() < 7 || logical[0] != 0x00 || logical[1] != 0x59) return false;
    const int length = logical[3] | (logical[4] << 8) | (logical[5] << 16);
    if (int(logical.size()) != length + 7) return false;
    payload.assign(logical.begin() + 6, logical.begin() + 6 + length);
    int sum = 0;
    for (uint8_t byte : payload) sum += byte;
    if (logical.back() != uint8_t(~sum)) return false;
    cmd = logical[2];
    return true;
}

bool sincoSelfTest() {
    const std::vector<uint8_t> query = sincoPacket(0x11, {});
    const std::vector<uint8_t> wire = sincoPack7(query);
    if (wire.size() < 4 || wire.front() != 0xF0 || wire.back() != 0xF7) return false;
    const std::vector<uint8_t> decoded = sincoUnpack7(wire);
    uint8_t cmd = 0;
    std::vector<uint8_t> payload;
    if (!sincoParse(decoded, cmd, payload)) return false;
    if (cmd != 0x11 || !payload.empty()) return false;

    const std::vector<uint8_t> write = sincoPacket(0x22, {5, 0x45, 0x03, 0x00, 0x00, 3, 0, 0, 0x00, 0x00, 0xFA});
    uint8_t writeCmd = 0;
    std::vector<uint8_t> writePayload;
    if (!sincoParse(sincoUnpack7(sincoPack7(write)), writeCmd, writePayload)) return false;
    return writeCmd == 0x22 && writePayload.size() == 11 && writePayload[8] == 0x00 && writePayload[10] == 0xFA;
}
