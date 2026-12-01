# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-01_

## ▶ Następny krok
- **Task:** `R-018` — Push → bułka, spawn, porażki
- **Szczegóły:** `docs/ROADMAP.md` → `### R-018`
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika (PRZYPOMNIJ na starcie sesji):**
  1. Żar i mruganie flary (R-017, `CoalBedComponent` + `view_mapping.dart`) wyglądają fatalnie — trzeba je przerobić.
  2. Użytkownik ma asset referencyjny (screen mockup) docelowego wyglądu gry — poproś o niego i połącz przeróbkę z pkt 1 (zdecydować: osobny task czy w ramach R-018/R-023).

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-019` Presentery Menu / HUD / Summary + przepływ AppState
- `R-020` Overlaye + kontrolki ekranowe
- `R-021` Best Score
- `R-023` VFX / juice (cząsteczki, shake, hitstop)
- `R-024` Juice UI + haptyka + LED

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-01 · `R-017` · gra tyka `RunSession` (kolejność D-019, damping z `session.params` na `SausageSpawned`), `CoalBedComponent` (16× `flame_glow` + `BlendMode.plus`, telegraph mruga, active świeci), cross-fade raw/cooked/burnt, debug-tekst F3, `view_mapping.dart` (czysty Dart), wąskie `InputSnapshotReader`/`LoopDriven`, `RunSession.sausageHeat` · 20 nowych testów · decyzje: D-025
- 2026-12-01 · `R-016` · `AppBootstrap` (config → input → gra, `http.Client` do `dispose`), `ActiveInputRouter` (core), `HotdogForgeGame` (clamp `dt`, klawiatura → `VirtualInputSink`, F3 debug), parówka-kapsuła 1 kg tylko w X, bandy na ramie rusztu, `ArtMetrics`, pola `physics.grillWidthM`/`maxFrameDtSec`, `sausageHalfWidthNorm` 0.03; po review: `router.take()` czyści stan po zmianie źródła, `KeyboardControls` (tylko klawisze gry, fokus), `clampFrameDt`, odporny `dispose` · 43 nowe testy · decyzje: D-024
- 2026-12-01 · `R-015` · `BleFrameDecoder` (dup/stale przed detektorem, resync po `bleStaleResyncCount` z resetem detektora), seam `BleCentral` + `UniversalBleCentral`, `BleTrikiSimulatorInput` (sealed `BleLinkStatus`, pierwsze urządzenie, bez auto-retry, odporny na zerwanie/`dispose` w trakcie łączenia, LED bez powtórek), uprawnienia BLE w manifeście, 29 nowych testów · decyzje: D-023
- 2026-12-01 · `R-014` · `BleProtocol` (UUID-y, format 14 B, `encodeLedState` jawnym switchem), `BleImuPacketParser` (`ImuSample?`, LE, ×1000, widoki), `BleSeqTracker` (sealed `SeqObservation`, półokno mod 2^16), 29 nowych testów · decyzje: D-022
- 2026-12-01 · `R-013` · `InputSourceSelector` (BLE > gyro > virtual, `lock()` po menu, wymuszone fallbacki w jedną stronę, watchdog czujnika), `PhoneGyroInput` (sensors_plus → `ImuGestureDetector`), `probeInputCapabilities`, pole `input.gyroSampleTimeoutMs`, portret w manifeście, 48 nowych testów · decyzje: D-021

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty przy pierwszym buildzie Androida.
- Live config: w RuntimeDeck wklej pełny JSON z §4.1 (m.in. nowe `physics.grillWidthM`/`maxFrameDtSec`, `sausageHalfWidthNorm` 0.03); na Web `X-API-Key` → preflight CORS — nieprzetestowane, sprawdzić przed releasem — D-011, D-024.
