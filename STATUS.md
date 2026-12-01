# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-01_

## ▶ Następny krok
- **Task:** `R-014` — BleImuPacketParser + kodowanie LED
- **Szczegóły:** `docs/ROADMAP.md` → `### R-014`
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika:** —

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-015` BleTrikiSimulatorInput + flow łączenia
- `R-016` Composition root + Forge2DGame + ruch parówki
- `R-017` RunSession w grze + wizualizacja żaru
- `R-018` Push → bułka, spawn, porażki
- `R-019` Presentery Menu / HUD / Summary + przepływ AppState

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-01 · `R-013` · `InputSourceSelector` (BLE > gyro > virtual, `lock()` po menu, wymuszone fallbacki w jedną stronę, watchdog czujnika), `PhoneGyroInput` (sensors_plus → `ImuGestureDetector`), `probeInputCapabilities`, pole `input.gyroSampleTimeoutMs`, portret w manifeście, 48 nowych testów · decyzje: D-021
- 2026-12-01 · `R-012` · `VirtualInputSink` + `FrameDrivenInput` (core), `KeyboardTouchInput` (rampa tiltu bez przestrzelenia, Push do najbliższej ramki, cooldown od ramki z Pushem, `advance(dt)` bez timerów), pole `input.virtualTiltRampPerSec`, 30 nowych testów · decyzje: D-020
- 2026-12-01 · audyt Flame · kod R-004…R-011 zostaje bez zmian (czysty `core`, brak własnych pętli); `docs/FLAME_GUIDELINES.md`, doprecyzowane R-012/R-016–R-018/R-020/R-023/R-025, sekcja Flame w skillu architektury · decyzje: D-019
- 2026-12-01 · `R-011` · `ControllerInputSource`/`ControllerFrame`/`InputSnapshot`, `ImuSample`, `ImuGestureDetector` (tilt EMA + martwa strefa, Push z uzbrojeniem i cooldownem, `reset()`, odporny na NaN/cofnięty czas/zawinięcie uint32), `InputLatch`, sekcja `input` + reguła cooldown↔kadencja Anti-Cheat, 43 nowe testy · decyzje: D-018
- 2026-12-01 · `R-010` · `RunSession` (`tick(dt, sausageX, push)` → sealed `GameEvent`: spawn, złote okno, flare, `Packed(streak)`, `RunFailed`), kolejka push → cook → tick, `restart()`, nowa sekcja configu `round`, 23 nowe testy · decyzje: D-017

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty przy pierwszym buildzie Androida.
- Live config: w RuntimeDeck wklej pełny JSON z §4.1 (brak pól `heat` D-013, sekcji `round`/`input` albo pól `input.virtualTiltRampPerSec`/`gyroSampleTimeoutMs` → fallback do assetu); na Web `X-API-Key` → preflight CORS, sprawdzić przy R-016 — D-011, D-017, D-018, D-020, D-021.
