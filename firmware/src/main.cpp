#include <FastLED.h>
#include <M5Unified.h>
#include <NimBLEDevice.h>

#include <atomic>

#include "triki_protocol.h"

namespace {

constexpr uint8_t kLedPin = 27;
constexpr int kLedCount = 25;
// Atom Matrix LEDs overheat the case above ~20 brightness.
constexpr uint8_t kLedBrightness = 20;
constexpr uint32_t kLedRefreshMs = 20;
constexpr uint32_t kBreathPeriodMs = 2000;
constexpr size_t kMaxHexTextCommandBytes = 16;
constexpr uint32_t kDiagnosticDelayMs = 500;
constexpr int kDiagnosticSamples = 20;
constexpr uint32_t kStreamLogPeriodMs = 1000;

// Connection interval 7.5-15 ms, so ~100 Hz frames need at most two notifies per event.
constexpr uint16_t kConnIntervalMin = 6;
constexpr uint16_t kConnIntervalMax = 12;
constexpr uint16_t kConnLatency = 0;
constexpr uint16_t kConnTimeout = 200;

CRGB leds[kLedCount];
NimBLECharacteristic* txCharacteristic = nullptr;

std::atomic<bool> connected{false};
std::atomic<bool> streaming{false};
std::atomic<int> ledState{0};
int demoLedState = -1;

const char* imuName() {
  switch (M5.Imu.getType()) {
    case m5::imu_bmi270:
      return "BMI270";
    case m5::imu_mpu6886:
      return "MPU6886";
    case m5::imu_mpu6050:
      return "MPU6050";
    case m5::imu_mpu9250:
      return "MPU9250";
    case m5::imu_sh200q:
      return "SH200Q";
    case m5::imu_none:
      return "none";
    default:
      return "unknown";
  }
}

class ServerCallbacks : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer* server, ble_gap_conn_desc* desc) override {
    ledState = 0;
    connected = true;
    server->updateConnParams(desc->conn_handle, kConnIntervalMin, kConnIntervalMax, kConnLatency, kConnTimeout);
    Serial.printf("Connected (IMU %s)\n", imuName());
  }

  void onDisconnect(NimBLEServer*) override {
    streaming = false;
    connected = false;
    Serial.println("Disconnected, advertising");
  }
};

void logRxWrite(const uint8_t* data, size_t length) {
  Serial.printf("RX %u B:", static_cast<unsigned>(length));
  for (size_t i = 0; i < length; ++i) Serial.printf(" %02X", data[i]);
  Serial.println();
}

class RxCallbacks : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic* characteristic) override {
    const NimBLEAttValue value = characteristic->getValue();
    logRxWrite(value.data(), value.length());

    const uint8_t* data = value.data();
    size_t length = value.length();
    uint8_t decoded[kMaxHexTextCommandBytes];
    const int decodedLength = triki::decodeHexText(data, length, decoded, sizeof(decoded));
    if (decodedLength > 0) {
      data = decoded;
      length = static_cast<size_t>(decodedLength);
      Serial.println("Decoded hex text command");
    }

    if (triki::isStartCommand(data, length)) {
      streaming = true;
      Serial.println("Start command -> streaming");
      return;
    }
    const int state = triki::parseLedCommand(data, length);
    if (state >= 0) {
      ledState = state;
      Serial.printf("LED state %d\n", state);
    } else {
      Serial.println("Ignored RX write");
    }
  }
};

void setupBle() {
  NimBLEDevice::init(triki::kDeviceName);
  NimBLEDevice::setPower(ESP_PWR_LVL_P9);

  NimBLEServer* server = NimBLEDevice::createServer();
  server->setCallbacks(new ServerCallbacks());
  server->advertiseOnDisconnect(true);

  NimBLEService* service = server->createService(triki::kServiceUuid);
  NimBLECharacteristic* rx =
      service->createCharacteristic(triki::kRxUuid, NIMBLE_PROPERTY::WRITE | NIMBLE_PROPERTY::WRITE_NR);
  rx->setCallbacks(new RxCallbacks());
  txCharacteristic = service->createCharacteristic(triki::kTxUuid, NIMBLE_PROPERTY::NOTIFY);
  service->start();

  // Flags (3) + 128-bit service UUID (18) + name (10) = 31 bytes, the legacy advertising limit.
  NimBLEAdvertisementData advData;
  advData.setFlags(BLE_HS_ADV_F_DISC_GEN | BLE_HS_ADV_F_BREDR_UNSUP);
  advData.setCompleteServices(NimBLEUUID(triki::kServiceUuid));
  advData.setName(triki::kDeviceName);

  NimBLEAdvertisementData scanResponse;
  scanResponse.setName(triki::kDeviceName);

  NimBLEAdvertising* advertising = NimBLEDevice::getAdvertising();
  advertising->setAdvertisementData(advData);
  advertising->setScanResponseData(scanResponse);
  advertising->start();
}

// Reads the IMU in Triki raw units (sensor axis order, before the protocol axis map).
bool readImuRaw(int16_t gyro[3], int16_t accel[3]) {
  if (!M5.Imu.isEnabled()) return false;
  M5.Imu.update();
  const auto data = M5.Imu.getImuData();
  for (int i = 0; i < 3; ++i) {
    gyro[i] = triki::toRawUnits(data.gyro.value[i], triki::kGyroLsbPerDps);
    accel[i] = triki::toRawUnits(data.accel.value[i], triki::kAccelLsbPerG);
  }
  return true;
}

void logStreamRate(const uint8_t* frame) {
  static uint32_t windowStartMs = millis();
  static uint32_t framesInWindow = 0;
  ++framesInWindow;
  const uint32_t nowMs = millis();
  if (nowMs - windowStartMs < kStreamLogPeriodMs) return;

  Serial.printf("TX %u frames/s, last:", static_cast<unsigned>(framesInWindow * 1000 / (nowMs - windowStartMs)));
  for (size_t i = 0; i < triki::kFrameLength; ++i) Serial.printf(" %02X", frame[i]);
  Serial.println();
  windowStartMs = nowMs;
  framesInWindow = 0;
}

void streamFrame() {
  int16_t gyro[3];
  int16_t accel[3];
  if (!readImuRaw(gyro, accel)) {
    static uint32_t lastWarnMs = 0;
    if (millis() - lastWarnMs >= 1000) {
      lastWarnMs = millis();
      Serial.println("IMU not available, nothing to stream");
    }
    return;
  }

  uint8_t frame[triki::kFrameLength];
  triki::packFrame(gyro, accel, frame);
  // A congested stack drops the frame; stale IMU data is worthless, so no queueing.
  txCharacteristic->notify(frame, sizeof(frame));
  logStreamRate(frame);
}

// LEDs are driven by FastLED, not M5.Led: M5Unified misdetects Atom Matrix v1.1 (touch heuristic
// on G27) and its LED bus failed to init, so M5.Led must stay unused to keep G27 free.
void setupLedMatrix() {
  FastLED.addLeds<WS2812, kLedPin, GRB>(leds, kLedCount);
  FastLED.setBrightness(kLedBrightness);
  FastLED.clear(true);
}

void fillLeds(const triki::Rgb& color, uint8_t scale) {
  fill_solid(leds, kLedCount, CRGB(color.r, color.g, color.b).nscale8_video(scale));
}

void refreshLeds(uint32_t nowMs) {
  if (connected) {
    fillLeds(triki::kLedColors[ledState.load()], 255);
  } else if (demoLedState >= 0) {
    fillLeds(triki::kLedColors[demoLedState], 255);
  } else {
    const uint32_t phase = nowMs % kBreathPeriodMs;
    const uint32_t half = kBreathPeriodMs / 2;
    const uint32_t ramp = phase < half ? phase : kBreathPeriodMs - phase;
    fillLeds(triki::kLedColors[0], static_cast<uint8_t>(24 + ramp * 200 / half));
  }
  FastLED.show();
}

// Averages samples so the press of the matrix button itself does not skew the reading.
void printImuAverage() {
  float gyroSum[3] = {0, 0, 0};
  float accelSum[3] = {0, 0, 0};
  for (int n = 0; n < kDiagnosticSamples; ++n) {
    int16_t gyro[3];
    int16_t accel[3];
    if (!readImuRaw(gyro, accel)) {
      Serial.printf("IMU not available (%s)\n", imuName());
      return;
    }
    for (int i = 0; i < 3; ++i) {
      gyroSum[i] += gyro[i] / triki::kGyroLsbPerDps;
      accelSum[i] += accel[i] / triki::kAccelLsbPerG;
    }
    delay(triki::kSamplePeriodUs / 1000);
  }
  const float n = kDiagnosticSamples;
  Serial.printf("%s avg of %d | gyro dps: %.1f %.1f %.1f | accel g: %.2f %.2f %.2f\n", imuName(), kDiagnosticSamples,
                gyroSum[0] / n, gyroSum[1] / n, gyroSum[2] / n, accelSum[0] / n, accelSum[1] / n, accelSum[2] / n);
}

}  // namespace

void setup() {
  auto config = M5.config();
  config.serial_baudrate = 115200;
  config.internal_imu = true;
  config.internal_spk = false;
  config.internal_mic = false;
  M5.begin(config);
  Serial.printf("Board detected: %s (id %d)\n",
                M5.getBoard() == m5::board_t::board_M5AtomMatrix ? "Atom Matrix" : "other",
                static_cast<int>(M5.getBoard()));

  setupLedMatrix();
  Serial.printf("IMU: %s\n", imuName());

  setupBle();
}

void loop() {
  static uint32_t nextSampleUs = micros();
  static uint32_t lastLedMs = 0;
  static bool wasConnected = false;

  const uint32_t nowUs = micros();
  if (static_cast<int32_t>(nowUs - nextSampleUs) >= 0) {
    if (streaming) streamFrame();
    nextSampleUs += triki::kSamplePeriodUs;
    // Resync after a stall instead of bursting stale catch-up frames.
    if (static_cast<int32_t>(nowUs - nextSampleUs) >= 0) nextSampleUs = nowUs + triki::kSamplePeriodUs;
  }

  M5.update();
  const uint32_t nowMs = millis();
  const bool isConnected = connected;
  if (isConnected != wasConnected) {
    wasConnected = isConnected;
    demoLedState = -1;
  }
  static uint32_t diagnosticDueMs = 0;
  static bool diagnosticPending = false;
  if (M5.BtnA.wasPressed() && !isConnected) demoLedState = (demoLedState + 1) % triki::kLedStateCount;
  if (M5.BtnA.wasReleased()) {
    diagnosticPending = true;
    diagnosticDueMs = nowMs + kDiagnosticDelayMs;
  }
  if (diagnosticPending && !streaming && static_cast<int32_t>(nowMs - diagnosticDueMs) >= 0) {
    diagnosticPending = false;
    printImuAverage();
  }
  if (nowMs - lastLedMs >= kLedRefreshMs) {
    lastLedMs = nowMs;
    refreshLeds(nowMs);
  }
  delay(1);
}
