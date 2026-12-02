#pragma once

#include <stddef.h>
#include <stdint.h>
#include <string.h>

namespace triki {

constexpr const char* kDeviceName = "Triki-M5";

constexpr const char* kServiceUuid = "6e400001-b5a3-f393-e0a9-e50e24dcca9e";
constexpr const char* kRxUuid = "6e400002-b5a3-f393-e0a9-e50e24dcca9e";
constexpr const char* kTxUuid = "6e400003-b5a3-f393-e0a9-e50e24dcca9e";

constexpr uint8_t kStartCommand[] = {0x20, 0x10, 0x00, 0xD0, 0x07, 0x68, 0x00, 0x03};
constexpr size_t kStartCommandLength = sizeof(kStartCommand);

constexpr uint8_t kFrameHeader0 = 0x22;
constexpr uint8_t kFrameHeader1 = 0x00;
constexpr size_t kFrameLength = 14;

// Triki raw scale; gyro saturates at +-250 deg/s like Triki's own range.
constexpr float kGyroLsbPerDps = 131.0f;
constexpr float kAccelLsbPerG = 2048.0f;

constexpr uint32_t kSamplePeriodUs = 10000;

// Extension outside the Triki protocol: [kLedOpcode, state].
constexpr uint8_t kLedOpcode = 0xF0;
constexpr uint8_t kLedStateCount = 4;

struct Rgb {
  uint8_t r;
  uint8_t g;
  uint8_t b;
};

// 0 idle, 1 cooking, 2 sweet spot, 3 danger.
constexpr Rgb kLedColors[kLedStateCount] = {
    {0, 64, 255},
    {255, 110, 0},
    {0, 255, 40},
    {255, 0, 0},
};

// Output axis i = sign * sensor axis src. Identity until calibrated against a real Triki.
struct AxisMap {
  uint8_t src;
  int8_t sign;
};

constexpr AxisMap kGyroAxisMap[3] = {{0, 1}, {1, 1}, {2, 1}};
constexpr AxisMap kAccelAxisMap[3] = {{0, 1}, {1, 1}, {2, 1}};

inline int16_t applySign(int16_t value, int8_t sign) {
  if (sign >= 0) return value;
  return value == INT16_MIN ? INT16_MAX : static_cast<int16_t>(-value);
}

// Converts a physical value (deg/s or g) to Triki raw units, saturating at the int16 range.
inline int16_t toRawUnits(float value, float lsbPerUnit) {
  const float scaled = value * lsbPerUnit;
  if (scaled >= 32767.0f) return INT16_MAX;
  if (scaled <= -32768.0f) return INT16_MIN;
  return static_cast<int16_t>(scaled >= 0.0f ? scaled + 0.5f : scaled - 0.5f);
}

inline void writeInt16Le(uint8_t* out, int16_t value) {
  const uint16_t raw = static_cast<uint16_t>(value);
  out[0] = static_cast<uint8_t>(raw & 0xFF);
  out[1] = static_cast<uint8_t>(raw >> 8);
}

inline void packFrame(const int16_t gyro[3], const int16_t accel[3], uint8_t out[kFrameLength]) {
  out[0] = kFrameHeader0;
  out[1] = kFrameHeader1;
  for (int i = 0; i < 3; ++i) {
    writeInt16Le(&out[2 + 2 * i], applySign(gyro[kGyroAxisMap[i].src], kGyroAxisMap[i].sign));
    writeInt16Le(&out[8 + 2 * i], applySign(accel[kAccelAxisMap[i].src], kAccelAxisMap[i].sign));
  }
}

inline bool isStartCommand(const uint8_t* data, size_t length) {
  return length == kStartCommandLength && memcmp(data, kStartCommand, kStartCommandLength) == 0;
}

inline int hexDigitValue(uint8_t c) {
  if (c >= '0' && c <= '9') return c - '0';
  if (c >= 'a' && c <= 'f') return c - 'a' + 10;
  if (c >= 'A' && c <= 'F') return c - 'A' + 10;
  return -1;
}

// Debug convenience for BLE tools that only send text: "201000D0..." or "20 10 00 D0 ..."
// (separators ' ', ':', '-'). Returns decoded length, or -1 when the write is not hex text.
// Binary protocol commands contain non-ASCII bytes, so they never decode here.
inline int decodeHexText(const uint8_t* data, size_t length, uint8_t* out, size_t capacity) {
  size_t count = 0;
  int high = -1;
  for (size_t i = 0; i < length; ++i) {
    const uint8_t c = data[i];
    if (c == ' ' || c == ':' || c == '-') {
      if (high >= 0) return -1;
      continue;
    }
    const int digit = hexDigitValue(c);
    if (digit < 0) return -1;
    if (high < 0) {
      high = digit;
      continue;
    }
    if (count >= capacity) return -1;
    out[count++] = static_cast<uint8_t>((high << 4) | digit);
    high = -1;
  }
  return (high >= 0 || count == 0) ? -1 : static_cast<int>(count);
}

// Returns the requested LED state, or -1 when the write is not a valid LED command.
inline int parseLedCommand(const uint8_t* data, size_t length) {
  if (length != 2 || data[0] != kLedOpcode || data[1] >= kLedStateCount) return -1;
  return data[1];
}

}  // namespace triki
