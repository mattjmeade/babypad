#include "babypad.hpp"
#include "input.hpp"
#include "sinco.hpp"

#include <CoreMIDI/CoreMIDI.h>

#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <cstring>
#include <mutex>
#include <string>
#include <vector>

namespace babypad {

static const int kPresetSize = 2931;
static const int kConfigSize = 11724;

struct Device::Impl {
    MIDIClientRef client = 0;
    MIDIPortRef inPort = 0;
    MIDIPortRef outPort = 0;
    MIDIEndpointRef privateSrc = 0;
    MIDIEndpointRef privateDst = 0;
    MIDIEndpointRef masterSrc = 0;

    std::mutex replyMutex;
    std::condition_variable replyCv;
    std::vector<uint8_t> reply;
    bool haveReply = false;
    std::vector<uint8_t> sysexAcc;

    std::mutex eventMutex;
    std::vector<Event> events;

    Pad pads[kPadCount];
    uint8_t channelPressure = 0;
    Rgb leds[kPadCount];
    Rgb lastSent[kPadCount];
    Rgb original[kPadCount];
    int rgbAddr[kPadCount];

    bool opened = false;
    bool unlocked = false;
    char status[160] = "Closed";
    char firmware[64] = "";
    int keepalive = 0;

    Impl() {
        for (int i = 0; i < kPadCount; ++i) {
            rgbAddr[i] = -1;
            lastSent[i] = {1, 1, 1};
        }
    }
};

static std::string endpointName(MIDIEndpointRef endpoint) {
    CFStringRef name = nullptr;
    if (MIDIObjectGetStringProperty(endpoint, kMIDIPropertyDisplayName, &name) != noErr || !name) return {};
    char buffer[256] = {0};
    CFStringGetCString(name, buffer, sizeof(buffer), kCFStringEncodingUTF8);
    CFRelease(name);
    return buffer;
}

static bool nameLooksLikePad(const std::string &name) {
    return name.find("STARRYPAD MINI") != std::string::npos ||
           name.find("SMC-PAD") != std::string::npos ||
           name.find("Pocket") != std::string::npos;
}

static MIDIEndpointRef findEndpoint(bool source, const char *role) {
    const ItemCount count = source ? MIDIGetNumberOfSources() : MIDIGetNumberOfDestinations();
    MIDIEndpointRef fallback = 0;
    for (ItemCount i = 0; i < count; ++i) {
        MIDIEndpointRef endpoint = source ? MIDIGetSource(i) : MIDIGetDestination(i);
        const std::string name = endpointName(endpoint);
        if (!nameLooksLikePad(name) && name.find("SINCO") == std::string::npos) continue;
        if (name.find(role) != std::string::npos) return endpoint;
        if (!fallback && name.find("SINCO") != std::string::npos) fallback = endpoint;
    }
    return fallback;
}

static void setStatus(Device::Impl *impl, const char *text) {
    std::snprintf(impl->status, sizeof(impl->status), "%s", text);
}

static void applyEvent(Device::Impl *impl, const Event &event) {
    if (event.type == EventType::ChannelPressure) {
        impl->channelPressure = event.pressure;
        for (int i = 0; i < kPadCount; ++i) {
            if (impl->pads[i].down) impl->pads[i].pressure = std::max(impl->pads[i].pressure, event.pressure);
        }
    } else if (event.pad >= 0 && event.pad < kPadCount) {
        Pad &pad = impl->pads[event.pad];
        pad.note = event.note;
        pad.channel = event.channel;
        if (event.type == EventType::Down) {
            pad.down = true;
            pad.velocity = event.velocity;
        } else if (event.type == EventType::Up) {
            pad.down = false;
            pad.pressure = 0;
        } else if (event.type == EventType::Pressure) {
            pad.pressure = event.pressure;
        }
    }
    std::lock_guard<std::mutex> lock(impl->eventMutex);
    impl->events.push_back(event);
}

static void pushSysex(Device::Impl *impl, const uint8_t *data, UInt16 length) {
    for (UInt16 i = 0; i < length; ++i) {
        const uint8_t value = data[i];
        if (value == 0xF0) impl->sysexAcc = {value};
        else if (!impl->sysexAcc.empty()) {
            impl->sysexAcc.push_back(value);
            if (value == 0xF7) {
                std::lock_guard<std::mutex> lock(impl->replyMutex);
                impl->reply = impl->sysexAcc;
                impl->haveReply = true;
                impl->sysexAcc.clear();
                impl->replyCv.notify_one();
            }
        }
    }
}

static void midiRead(const MIDIPacketList *list, void *refCon, void *connRefCon) {
    auto *impl = static_cast<Device::Impl *>(refCon);
    const bool master = connRefCon != nullptr;
    const MIDIPacket *packet = &list->packet[0];
    for (UInt32 i = 0; i < list->numPackets; ++i) {
        if (packet->length > 0 && (packet->data[0] == 0xF0 || !impl->sysexAcc.empty())) {
            pushSysex(impl, packet->data, packet->length);
        } else if (master) {
            Event event;
            if (parseMidi(packet->data, packet->length, event)) applyEvent(impl, event);
        }
        packet = MIDIPacketNext(packet);
    }
}

static bool sendBytes(Device::Impl *impl, const std::vector<uint8_t> &bytes) {
    std::vector<uint8_t> storage(sizeof(MIDIPacketList) + bytes.size() + 32);
    auto *list = reinterpret_cast<MIDIPacketList *>(storage.data());
    MIDIPacket *packet = MIDIPacketListInit(list);
    packet = MIDIPacketListAdd(list, storage.size(), packet, 0, bytes.size(), bytes.data());
    return packet && MIDISend(impl->outPort, impl->privateDst, list) == noErr;
}

static bool transact(Device::Impl *impl, uint8_t cmd, const std::vector<uint8_t> &payload,
                     uint8_t &replyCmd, std::vector<uint8_t> &replyPayload) {
    {
        std::lock_guard<std::mutex> lock(impl->replyMutex);
        impl->haveReply = false;
        impl->reply.clear();
    }
    if (!sendBytes(impl, sincoPack7(sincoPacket(cmd, payload)))) return false;
    std::unique_lock<std::mutex> lock(impl->replyMutex);
    if (!impl->replyCv.wait_for(lock, std::chrono::milliseconds(1500), [&] { return impl->haveReply; })) return false;
    return sincoParse(sincoUnpack7(impl->reply), replyCmd, replyPayload);
}

static bool readRegion(Device::Impl *impl, uint8_t region, int address, int length, std::vector<uint8_t> &body) {
    std::vector<uint8_t> payload = {
        region,
        uint8_t(address & 0xFF), uint8_t((address >> 8) & 0xFF),
        uint8_t((address >> 16) & 0xFF), uint8_t((address >> 24) & 0xFF),
        uint8_t(length & 0xFF), uint8_t((length >> 8) & 0xFF), uint8_t((length >> 16) & 0xFF)};
    uint8_t cmd = 0;
    std::vector<uint8_t> reply;
    if (!transact(impl, 0x23, payload, cmd, reply) || cmd != 0x23 || int(reply.size()) < 8 + length) return false;
    body.assign(reply.begin() + 8, reply.begin() + 8 + length);
    return true;
}

static bool writeRgb(Device::Impl *impl, int address, Rgb color) {
    std::vector<uint8_t> payload = {
        5,
        uint8_t(address & 0xFF), uint8_t((address >> 8) & 0xFF),
        uint8_t((address >> 16) & 0xFF), uint8_t((address >> 24) & 0xFF),
        3, 0, 0, color.r, color.g, color.b};
    uint8_t cmd = 0;
    std::vector<uint8_t> reply;
    return transact(impl, 0x22, payload, cmd, reply) && cmd == 0x00 && !reply.empty() && reply[0] == 0x00;
}

static bool colorMoved(Rgb a, Rgb b) {
    return std::abs(int(a.r) - int(b.r)) >= 8 ||
           std::abs(int(a.g) - int(b.g)) >= 8 ||
           std::abs(int(a.b) - int(b.b)) >= 8;
}

Device::Device() : impl_(new Impl) {}

Device::~Device() {
    close();
    delete impl_;
}

bool Device::open() {
    if (impl_->opened) return true;
    if (MIDIClientCreate(CFSTR("BabyPad"), nullptr, nullptr, &impl_->client) != noErr) {
        setStatus(impl_, "MIDI client failed");
        return false;
    }
    if (MIDIInputPortCreate(impl_->client, CFSTR("BabyPad In"), midiRead, impl_, &impl_->inPort) != noErr ||
        MIDIOutputPortCreate(impl_->client, CFSTR("BabyPad Out"), &impl_->outPort) != noErr) {
        setStatus(impl_, "MIDI ports failed");
        return false;
    }

    impl_->privateSrc = findEndpoint(true, "Private");
    impl_->privateDst = findEndpoint(false, "Private");
    impl_->masterSrc = findEndpoint(true, "Master");
    if (!impl_->privateSrc || !impl_->privateDst || !impl_->masterSrc) {
        setStatus(impl_, "Pad ports not found");
        return false;
    }
    MIDIPortConnectSource(impl_->inPort, impl_->privateSrc, nullptr);
    MIDIPortConnectSource(impl_->inPort, impl_->masterSrc, reinterpret_cast<void *>(1));
    impl_->opened = true;
    setStatus(impl_, "Ports open");
    return true;
}

bool Device::unlock() {
    if (!impl_->opened && !open()) return false;

    uint8_t cmd = 0;
    std::vector<uint8_t> reply;
    if (!transact(impl_, 0x11, {}, cmd, reply) || cmd != 0x11) {
        setStatus(impl_, "Private port did not answer");
        return false;
    }
    std::snprintf(impl_->firmware, sizeof(impl_->firmware), "%s",
                  reinterpret_cast<const char *>(reply.data()));

    std::vector<uint8_t> global;
    if (!readRegion(impl_, 4, 0, 12, global) || global.size() < 11) {
        setStatus(impl_, "Could not read pad globals");
        return false;
    }
    int preset = global[10];
    if (preset < 0 || preset > 3) preset = 0;

    std::vector<uint8_t> config;
    config.reserve(kConfigSize);
    for (int address = 0; address < kConfigSize; address += 512) {
        const int length = std::min(512, kConfigSize - address);
        std::vector<uint8_t> chunk;
        if (!readRegion(impl_, 5, address, length, chunk)) {
            setStatus(impl_, "Config dump failed");
            return false;
        }
        config.insert(config.end(), chunk.begin(), chunk.end());
    }

    const int start = preset * kPresetSize;
    const int end = std::min(int(config.size()), start + kPresetSize);
    int found = 0;
    for (int i = start; i <= end - 8; ++i) {
        if (config[i] == 0x09 && config[i + 2] == 0x00 && config[i + 3] == 0x7F && config[i + 7] == 0xFF) {
            const int note = config[i + 1];
            const int index = padIndexForNote(note);
            if (note >= 36 && note <= 51 && index >= 0) {
                impl_->rgbAddr[index] = i + 4;
                impl_->original[index] = {config[i + 4], config[i + 5], config[i + 6]};
                impl_->pads[index].note = uint8_t(note);
                found += 1;
            }
            i += 7;
        }
    }
    if (found != 16) {
        setStatus(impl_, "Could not map 16 pad colors");
        return false;
    }
    impl_->unlocked = true;
    setStatus(impl_, "LED unlock ready");
    return true;
}

void Device::close() {
    if (impl_->unlocked) {
        for (int i = 0; i < kPadCount; ++i) {
            if (impl_->rgbAddr[i] >= 0) writeRgb(impl_, impl_->rgbAddr[i], impl_->original[i]);
        }
        impl_->unlocked = false;
    }
    if (impl_->inPort) MIDIPortDispose(impl_->inPort);
    if (impl_->outPort) MIDIPortDispose(impl_->outPort);
    if (impl_->client) MIDIClientDispose(impl_->client);
    impl_->inPort = impl_->outPort = 0;
    impl_->client = 0;
    impl_->opened = false;
    setStatus(impl_, "Closed");
}

void Device::tick() {
    if (!impl_->unlocked) return;
    impl_->keepalive += 1;
    if (impl_->keepalive % 10 == 0) {
        std::vector<uint8_t> global;
        readRegion(impl_, 4, 0, 12, global);
    }
    if (impl_->keepalive % 2 != 0) return;
    for (int i = 0; i < kPadCount; ++i) {
        if (impl_->rgbAddr[i] < 0) continue;
        if (colorMoved(impl_->leds[i], impl_->lastSent[i]) && writeRgb(impl_, impl_->rgbAddr[i], impl_->leds[i])) {
            impl_->lastSent[i] = impl_->leds[i];
        }
    }
}

bool Device::poll(Event &event) {
    std::lock_guard<std::mutex> lock(impl_->eventMutex);
    if (impl_->events.empty()) return false;
    event = impl_->events.front();
    impl_->events.erase(impl_->events.begin());
    return true;
}

const Pad &Device::pad(int index) const {
    static Pad empty;
    if (index < 0 || index >= kPadCount) return empty;
    return impl_->pads[index];
}

uint8_t Device::channelPressure() const { return impl_->channelPressure; }

void Device::setLed(int index, Rgb color) {
    if (index < 0 || index >= kPadCount) return;
    impl_->leds[index] = color;
}

void Device::fill(Rgb color) {
    for (int i = 0; i < kPadCount; ++i) impl_->leds[i] = color;
}

bool Device::ready() const { return impl_->unlocked; }
const char *Device::status() const { return impl_->status; }
const char *Device::firmware() const { return impl_->firmware; }

}  // namespace babypad
