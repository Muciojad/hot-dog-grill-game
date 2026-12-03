# HOT-DOG GRILL RUSH — Specyfikacja Projektu (GDD + Architektura + Claude Workflow)

## 1. Cel projektu i kontekst
Minimalistyczna, wysokoadrenalinowa gra zręcznościowa 2D (*top-down*) stworzona we **Flutter + Flame + Forge2D**, zaprojektowana pod fizyczny kontroler bezprzewodowy **BLE** symulujący urządzenie **Triki** (przy użyciu **M5Stack Atom Matrix** jako BLE GATT Server, z fallbackiem na żyroskop telefonu oraz sterowanie klawiaturą/dotykiem w wersji **Flutter Web**).

Projekt demonstruje:
- czystą architekturę (SOLID, Constructor DI, State Machine, idiomatyczne MVP dla Fluttera, separacja czystego Darta od silnika gry i UI),
- pełne podejście **data-driven** z live-konfiguracją pobieraną z zewnętrznego serwisu **RuntimeDeck** (Redis-backed JSON API) i deterministycznym fallbackiem lokalnym,
- komunikację **BLE** przez binarny protokół GATT (`universal_ble` — działanie na Mobile i Web Bluetooth),
- deterministyczny, przetestowany jednostkowo moduł **Anti-Cheat** oparty na telemetrii sesji,
- krótką pętlę *fail-retry* nastawioną na bicie własnego rekordu (High Score) oraz pipeline CI/CD.

---

## 2. Core Loop i Mechanika Gry

### 2.1. Perspektywa i orientacja
- **Widok:** Strictly Top-Down (kamera 90° z góry na ruszt grilla).
- **Kadr:** zawsze 9:16 na każdej platformie (także Web) — wyśrodkowany, skalowany do okna ("contain"); poza kadrem neutralne tło strony. Górne 70% kadru = pole gry: ruszt (asset 9:16) przycięty w pionie w metalowej ramie, której otwór = szerokość rusztu; dolne 30% = stały panel HUD (pasek wysmażenia, dźwięk, przyciski dotykowe) — D-029.
- **Orientacja parówki:** Pionowa (`|`). Gracz turla ją w osi poziomej **X (lewo–prawo)** po ruszcie.
- **Fizyka (Forge2D):** Parówka jest ciałem dynamicznym (`BodyType.dynamic`) poruszającym się po osi X (ograniczonym niewidzialnymi bandami rusztu z lekkim odbiciem i tłumieniem `linearDamping`). Przechylenie kontrolera (`Tilt`) przekłada się na poziomą siłę działającą na parówkę. Wizualne „turlanie się” parówki wynika z jej prędkości liniowej `vx`.

### 2.2. System ognia (Ciągłe pole ciepła 1D + Flare-Ups)
- Szerokość rusztu (znormalizowana `x ∈ [-1.0, 1.0]`) reprezentowana jest przez dyskretną siatkę `N = 16` komórek ciepła (`HeatField`).
- Wartość ciepła w każdej komórce (`0.0` – wygaszone, `1.0` – normalny żar, `3.5` – buchnięcie płomienia) jest generowana w czasie rzeczywistym przez:
  1. **Bazowy szum węgielków:** wygładzony 1D szum (suma fal sinusoidalnych / 1D value noise) dryfujący w czasie — płynnie przesuwa gorące i chłodniejsze strefy (lewa/środek/prawa) i przekłada się bezpośrednio na świecenie węgielków pod rusztem.
  2. **Flare-Ups (Buchnięcia ognia):** okresowe zdarzenia w losowym przedziale X:
     - Faza 1 (`Telegraph`): strefa narastająco się rozżarza przez `telegraphDuration` (pomarańczowy blask z lekkim, pogłębiającym się pulsem; żółte płomienie dopiero w fazie `Active`).
     - Faza 2 (`Active`): gwałtowny skok temperatury (płomień + iskry + lekki screen shake) przez `flareDuration`.
  3. **Kapiący tłuszcz (`GreaseField`, D-034):** deterministycznie (tylko pozycja + `dt`) — parówka w stanie `Grilling` kapie na komórki pod sobą (środek komórki w zasięgu połowy szerokości parówki + komórka zawierająca jej środek, więc na granicy obie). Postój `igniteAfterSec / dripScale` zapala komórkę; niezapalony tłuszcz poza parówką wsiąka (`soakDecayPerSec`). Płonąca komórka narasta do pełnego ognia przez `fireRampSec` i gaśnie liniowo przez `burnoutSec` po odjeździe parówki (plama zostaje jako pułapka także dla kolejnej parówki; `restart` runu ją czyści). Mnożnik komórki `1 + (heatMultiplier − 1) · fire`, łącznie z Flare-Upem `min(flare · grease, combinedHeatMultiplierCap)`. Zapłon → `GameEvent` `GreaseIgnited(x)` (błysk + iskry + shake); płonące komórki emitują ciągłe płomienie (`juice.greaseFlamesPerSec` × `fire`). Cel: zapłon po ~1–1.25 s postoju bucha od razu (`fireRampSec` 0.05) na dużym mnożniku (×3–3.5), pasek skacze o kilka punktów — panika, nie bonus.
- **Próbkowanie ciepła przez parówkę:** `heat = average(heatAt(x - halfWidth), heatAt(x), heatAt(x + halfWidth))`, `doneness += heat * baseCookRate * dt`. Parówka leżąca na granicy stref naturalnie przyjmuje średnią z obu.

### 2.3. Pasek wysmażenia i warunki rundy
Każda parówka ma wartość `doneness ∈ [0.0, 1.2+]` (gdzie `1.0` = 100%):
- **`doneness < targetMin`** → **SUROWA** (próba zdjęcia gestem `Push` kończy run porażką).
- **`targetMin <= doneness <= targetMax`** → **IDEALNA** (złote okno — wyraźny bracket na pasku + złoty połysk parówki).
- **`doneness > targetMax`** → **SPALONA** (natychmiast kończy run porażką — czarny dym i zwęglenie).
- **Timer zamówienia (`roundTimeLimit`):** każda parówka ma pasek czasu (`11.0s → 5.5s`). Przekroczenie czasu = porażka (`FailReason.timeout`), co wymusza aktywne szukanie gorących stref zamiast stania w zimnym miejscu.

### 2.4. Sterowanie (2 gesty)
1. **`Tilt` (lewo–prawo):** ciągły wektor `[-1.0, 1.0]` sterujący turlaniem parówki po ruszcie.
2. **`Push` / `Punch` (wyraźny impuls akcelerometru):** pakuje parówkę z rusztu prosto do bułki!
   - W oknie `[targetMin, targetMax]`: parówka przelatuje (~0.35 s), malejąc, do licznika hot-dogów w prawym górnym rogu kadru; po dolocie **+1 do licznika (Streak)** z pop-em, burst cząsteczek, spawn kolejnej parówki.
   - Poniżej `targetMin`: natychmiastowy Fail (`FailReason.undercooked`).

### 2.5. Skalowanie trudności (Difficulty Curve)
Czystodartowa klasa `DifficultyCurve` (interpolowane keyframes + lekka fala sinusoidalna „oddechu” co ~5 parówek, z trendem rosnącym aż do poziomu mistrzowskiego przy **15+ parówkach**; D-042).

Parametr `difficulty ∈ [0.0, 1.0]` steruje wartościami z konfiguracji JSON. Złote okno jest losowane per parówka (wstrzyknięty `Random`, seed runu → odtwarzalne): szerokość z pasma `[windowWidthMinRange.lerp(d), windowWidthMaxRange.lerp(d)]`, pozycja dowolna w stałych granicach `windowBounds` (D-034):
| Parametr | Parówka #1 (`d=0.0`) | Parówka #8 (`d=0.5`) | Parówka #15+ (`d=1.0`) |
| :--- | :---: | :---: | :---: |
| Szerokość okna sukcesu `[targetMin, targetMax]` (losowa pozycja w `windowBounds` `[0.65, 0.90]`) | `17–21%` | `~10.5–15%` | `4–9%` |
| Czas na parówkę (`roundTimeLimit`) | `9.5 s` | `7.5 s` | `5.5 s` |
| Prędkość dryfu ognia (`noiseSpeed`) | `0.35` | `0.85` | `1.50` |
| Interwał / telegraph Flare-Upów | brak do #3 / `0.90 s` | co `3.2 s` / `0.60 s` | co `1.6 s` / `0.35 s` |
| Tłumienie na ruszcie (`linearDamping`) | `4.5` (pewna kontrola) | `3.2` | `2.2` (śliski tłuszcz!) |
| Tłuszcz: zapłon po postoju / mnożnik ognia (`grease.dripScaleRange`, `grease.heatMultiplierRange`) | `1.25 s` / `×3.0` | `~1.1 s` / `×3.25` | `1.0 s` / `×3.5` (cap) |

### 2.6. Przepływ ekranów (Minimal UI — zero ustawień i zbędnych ekranów)
1. **Start Menu:** Tytuł gry, Best Score, przycisk połączenia **BLE** (Triki / Triki-mimic, Web Bluetooth), dyskretny status wejścia oraz źródła configu (`LIVE • RuntimeDeck` / `LOCAL`), przycisk **PLAY** (na klawiaturze też Enter). Gest `Push` działa tylko w trakcie rundy — w menu i na podsumowaniu jest ignorowany (D-042).
2. **Gameplay (HUD):** Licznik `Streak`, pasek wysmażenia z dynamicznie zwężającym się złotym oknem `[targetMin, targetMax]`, cienki pasek czasu zamówienia, widok grilla/parówki.
3. **Run Summary (po porażce):** Powód porażki (Spalona / Surowa / Czas minął), wynik bieżący, badge **NEW RECORD!**, dyskretny badge weryfikacji Anti-Cheat, przycisk **TAP TO RETRY** (dotyk albo Enter; instant restart < 0.3 s). `Push` nie robi retry, żeby gest z ostatniej parówki nie przeskakiwał podsumowania.

---

## 3. Abstrakcja Kontrolera (BLE + Fallbacki)

Interfejs `ControllerInputSource` (`abstract interface class`) wystawia strumień `ControllerFrame` (`timestampMs`, `seqNum`, `ax`, `ay`, `az`, `gx`, `tiltX`, `isPushTriggered`) oraz metodę opcjonalnego feedbacku LED `sendHapticOrLedState(ControllerFeedbackState state)`.

Implementacje w `lib/infrastructure/input/`:
1. **`BleTrikiSimulatorInput` (priorytet sprzętowy, pakiet `universal_ble`, licencja BSD-3). Protokół Żabka Triki (D-039):**
   - Łączy się z oryginalnym Triki albo z M5Stack Atom Matrix z firmware Triki-mimic (`firmware/`, nazwa `Triki-M5`). Działa w przeglądarce (Web Bluetooth w Chrome/Edge, po HTTPS albo na localhost) i na Androidzie.
   - **Skan po nazwie** z prefiksem `Triki`, bo oryginał może nie ogłaszać usługi. Usługa NUS `6e400001-b5a3-f393-e0a9-e50e24dcca9e` idzie w `optionalServices`, bez czego Web Bluetooth nie pozwala jej otworzyć. Na Web przycisk „Connect controller” jest widoczny, gdy istnieje `navigator.bluetooth`; stanu adaptera nie sprawdzamy, a błędy widać dopiero po kliknięciu.
   - **Sesja:** connect → subscribe na TX `…0003` (Notify) → zapis komendy startowej `20 10 00 D0 07 68 00 03` na RX `…0002`, z odpowiedzią (błąd zapisu kończy próbę). Przed tą komendą urządzenie nic nie wysyła. Po każdym ponownym połączeniu komenda leci jeszcze raz.
   - **Ramka TX (14 B):** `22 00` + `int16` LE gyroX, gyroY, gyroZ, accelX, accelY, accelZ. Skala to 2048 LSB/g i 131 LSB/(°/s), w grze przeliczane na g i rad/s. Częstotliwość ok. 100 Hz. Notyfikacja może zawierać kilka ramek, wtedy jest cięta po 14 B. Ramki z innym nagłówkiem i niepełną resztę pomijamy bez błędu.
   - **Czas i kolejność:** protokół nie ma znacznika czasu ani numeru sekwencji. `timestampMs` to czas przyjścia notyfikacji (monotoniczny zegar, ramki z jednej notyfikacji mają ten sam czas), a `seqNum` to lokalny licznik `uint16`.
   - **Osie:** oś akcelerometru sterująca tiltem i jej znak pochodzą z `input.bleTiltAxis` / `input.bleTiltInverted`. Push liczy moduł wektora, więc od mapowania nie zależy.
   - **LED (rozszerzenie spoza protokołu Triki):** zapis bez odpowiedzi `F0 <stan>` na RX (`0=idle/blue`, `1=cooking/orange`, `2=sweet_spot/green`, `3=danger_or_burnt/red`). Wysyłany tylko do urządzeń, których nazwa zaczyna się od `Triki-M5`. Do oryginału poza komendą startową nic nie wysyłamy.
   - Czystodartowe `BleImuPacketParser` i `BleFrameDecoder` w `lib/core/input/` mają testy jednostkowe, w tym na ramki złe, krótkie i sklejone.
2. **`PhoneGyroInput`:** sensory telefonu (`sensors_plus`) + filtr dolnoprzepustowy.
3. **`KeyboardTouchInput`:** strzałki/A-D lub przeciąganie = `Tilt`, Spacja / przycisk „PACK!” = `Push` (domyślny fallback w Flutter Web).

---

## 4. Live Configuration (RuntimeDeck + Fallback + Sekrety)

Konfiguracja gry nie jest hardkodowana w logice. Wszystkie parametry pochodzą z modelu `GameConfig` ładowanego przez `GameConfigRepository` (`abstract interface class`) zwracającego `ConfigLoadResult(GameConfig config, ConfigSource source)`.

### 4.1. Przykładowy kontrakt JSON (`assets/config/grill_config.json` i RuntimeDeck)
```json
{
  "schemaVersion": 1,
  "heat": {
    "cellCount": 16,
    "baseCookRate": 0.16,
    "baseHeat": 1.0,
    "noiseAmplitude": 0.45,
    "flareUpHeatMultiplier": 3.4,
    "flareUpDurationSec": 1.1,
    "flareUpZoneHalfWidthNorm": 0.25,
    "flareUpStartRound": 3
  },
  "grease": {
    "igniteAfterSec": 1.25,
    "soakDecayPerSec": 2.0,
    "fireRampSec": 0.05,
    "burnoutSec": 1.5,
    "dripScaleRange": [1.0, 1.25],
    "heatMultiplierRange": [3.0, 3.5],
    "combinedHeatMultiplierCap": 6.5
  },
  "physics": {
    "tiltForce": 28.0,
    "wallRestitution": 0.35,
    "sausageHalfWidthNorm": 0.09,
    "grillWidthM": 10.0,
    "maxFrameDtSec": 0.05
  },
  "difficulty": {
    "maxRoundForFullScale": 15,
    "breathWavePeriod": 5,
    "breathWaveAmplitude": 0.08,
    "windowBounds": [0.65, 0.90],
    "windowWidthMinRange": [0.17, 0.04],
    "windowWidthMaxRange": [0.21, 0.09],
    "roundTimeLimitRangeSec": [9.5, 5.5],
    "noiseSpeedRange": [0.35, 1.50],
    "flareUpIntervalRangeSec": [4.2, 1.6],
    "flareUpTelegraphRangeSec": [0.90, 0.35],
    "linearDampingRange": [4.5, 2.2]
  },
  "antiCheat": {
    "maxPushCadenceHz": 8.0,
    "minRoundDurationMs": 900,
    "cookIntegrityTolerance": 0.12,
    "minHardwareGyroVariance": 0.00001
  },
  "feedback": {
    "dangerHeatRatio": 2.5,
    "dangerTimeLeftSec": 1.5,
    "windowPulseHz": 2.5,
    "dangerPulseHz": 5.0,
    "summaryIntroSec": 0.25
  },
  "round": {
    "spawnDurationSec": 0.5,
    "packAnimationSec": 0.35,
    "retryLockSec": 0.25,
    "failRevealSec": 1.0
  },
  "input": {
    "tiltFullScaleG": 0.5,
    "tiltDeadZone": 0.05,
    "tiltFilterTimeConstantMs": 80,
    "pushThresholdG": 1.2,
    "pushCooldownMs": 250,
    "virtualTiltRampPerSec": 6.0,
    "gyroSampleTimeoutMs": 1000,
    "bleTiltAxis": "x",
    "bleTiltInverted": false
  },
  "juice": {
    "maxParticles": 220,
    "maxEmitters": 24,
    "trailBudgetShare": 0.6,
    "flareSparkCount": 40,
    "greaseSparkCount": 14,
    "greaseFlashSizeM": 3.0,
    "greaseFlamesPerSec": 25.0,
    "sparkSpeedMps": 18.0,
    "sparkLifetimeSec": 0.45,
    "sparkStreakSec": 0.04,
    "sparkWidthM": 0.12,
    "sparkSideSpreadRad": 0.6,
    "flareFlashSizeM": 5.0,
    "burnFlamesPerSec": 30.0,
    "burnFlameLifetimeSec": 0.5,
    "burnFlameSizeM": 1.6,
    "shakeAmplitudeM": 0.12,
    "shakeDurationSec": 0.25,
    "shakeFrequencyHz": 24.0,
    "hitstopSec": 0.07,
    "hitstopTimeScale": 0.05,
    "squashAmount": 0.22,
    "squashDurationSec": 0.09,
    "burstStarSizeM": 1.8,
    "burstStarDurationSec": 0.4,
    "burstStarSpinTurns": 0.25,
    "packBurstCount": 16,
    "packBurstSpeedMps": 3.5,
    "steamPerSecAtBaseHeat": 5.0,
    "steamLifetimeSec": 0.9,
    "smokePerSecWhenBurnt": 8.0,
    "smokeLifetimeSec": 1.2,
    "burntSmokeCount": 20,
    "undercookedPuffCount": 6,
    "goldenShimmerPeriodSec": 0.8,
    "goldenShimmerOpacity": 0.55,
    "leanRadPerMps": 0.04,
    "maxLeanRad": 0.22
  },
  "audio": {
    "musicVolume": 0.65,
    "sfxVolume": 0.95,
    "maxVoicesPerCue": 3,
    "fireMinGapSec": 0.35,
    "dripsPerSecAtBaseHeat": 1.2,
    "maxDripsPerSec": 4.0
  }
}
```

## 5. Proponowane warstwy (struktura katalogów)
```text
.github/workflows/
└── ci_deploy.yml                      # analyze -> test -> build web (Secrets) -> GitHub Pages
assets/
├── config/
│   └── grill_config.json              # Lokalny fallback i wzorzec kontraktu JSON
├── audio/                             # MP3 z art_src/sfx-raw (tool/prepare_audio.sh) + CREDITS.md
└── images/                            # AI-generated top-down PNG assets
env.example.json                       # Szablon konfiguracji (env.json w .gitignore!)

lib/
├── main.dart                          # Entrypoint -> uruchamia AppBootstrap
├── app/
│   ├── app_env.dart                   # String.fromEnvironment dla RuntimeDeck
│   └── app_bootstrap.dart             # Composition Root (czyste Constructor Injection)
├── config/
│   ├── game_config.dart               # Niemutowalne modele konfiguracji + walidacja + fromJson
│   └── config_repository.dart         # abstract interface class GameConfigRepository
├── core/                              # 100% CZYSTY DART (ZERO importów flutter/flame!)
│   ├── difficulty/
│   │   └── difficulty_curve.dart      # Interpolacja krzywej + fala oddechu
│   ├── simulation/
│   │   ├── heat_field.dart            # 1D ciągłe pole ciepła + Flare-Ups
│   │   ├── sausage_cook_model.dart    # Model smażenia, oceny raw/ideal/burnt
│   │   └── round_rules.dart           # Walidacja wyniku rundy i timera
│   ├── state/
│   │   ├── app_state.dart             # sealed class: StartMenu | Playing | RunSummary
│   │   └── round_state.dart           # sealed class: Spawning | Grilling | Packing | Failed
│   ├── input/
│   │   ├── controller_input_source.dart # abstract interface class + ControllerFrame
│   │   ├── ble_imu_packet_parser.dart # Czysty parser 14-bajtowych ramek BLE
│   │   └── gesture_detector.dart      # Filtracja IMU + detekcja Push (debounce)
│   ├── anticheat/
│   │   ├── telemetry.dart
│   │   └── anticheat_validator.dart
│   └── persistence/
│       └── score_repository.dart      # Interfejs na Best Score
├── infrastructure/                    # Implementacje BLE, HTTP, Storage
│   ├── config/
│   │   ├── asset_json_config_repository.dart
│   │   └── remote_with_fallback_config_repository.dart
│   ├── input/
│   │   ├── ble_triki_simulator_input.dart # universal_ble
│   │   ├── phone_gyro_input.dart
│   │   └── keyboard_touch_input.dart
│   └── persistence/
│       └── local_score_repository.dart
├── game/                              # Warstwa prezentacji i fizyki (Flame + Forge2D)
│   ├── hotdog_forge_game.dart         # Cienki koordynator Forge2DGame
│   └── components/
│       ├── grill_background_component.dart
│       ├── coal_bed_component.dart    # Wizualizacja 16 komórek żaru + Flare-Upów
│       ├── sausage_body_component.dart# Forge2D BodyComponent + cross-fade 3 stanów sprite'a
│       ├── bun_target_component.dart  # Bułka na górze ekranu (cel przelotu przy Push)
│       └── vfx_manager.dart           # Cząsteczki pary/dymu/iskier + screen shake
└── ui/                                # Idiomatyczne MVP dla Fluttera (Overlays)
    ├── presenters/                    # Czysty Dart + ValueNotifier<UiState> (bez Material UI)
    │   ├── menu_presenter.dart
    │   ├── hud_presenter.dart
    │   └── summary_presenter.dart
    └── overlays/                      # Głupie Widgety obserwujące Presenterów
        ├── start_menu_overlay.dart
        ├── hud_overlay.dart
        └── summary_overlay.dart

test/
├── config/
│   └── game_config_test.dart
└── core/
    ├── difficulty_curve_test.dart
    ├── heat_field_test.dart
    ├── sausage_cook_model_test.dart
    ├── state_machine_test.dart
    ├── ble_imu_packet_parser_test.dart
    ├── gesture_detector_test.dart
    └── anticheat_validator_test.dart
```
