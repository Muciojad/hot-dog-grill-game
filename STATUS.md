# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-01_

## ▶ Następny krok
- **Task:** `R-010` — RunSession + zdarzenia domenowe
- **Szczegóły:** `docs/ROADMAP.md` → `### R-010`
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika:** —

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-011` ControllerInputSource + GestureDetector
- `R-012` Wirtualny kontroler (klawiatura + dotyk)
- `R-013` Żyroskop telefonu + automatyczny wybór wejścia

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-01 · `R-009` · sealed `AppState` (StartMenu/Playing/RunSummary) i `RoundState` (Spawning/Grilling/Packing/Failed) z `on(event)`, niedozwolone przejście = no-op, pełna macierz przejść w testach (55) · decyzje: D-016
- 2026-12-01 · `R-008` · `SausageCookModel` (`cook`, domknięte okno `gradeOf`, bez limitu doneness), `RoundRules` + sealed `RoundOutcome` (burnt > timeout, `>=` limit, wynik końcowy idempotentny), `FailReason`, 25 testów · decyzje: D-015
- 2026-12-01 · `R-007` · `HeatField` (szum 3 fal, `heatAt` z interpolacją/clampem, `sampleSausage`, read-only `cells`), `FlareCycle` + sealed `FlarePhase` (kolejkowanie, przeskok pełnych cykli), 3 nowe pola `HeatConfig`, 35 nowych testów · decyzje: D-013
- 2026-12-01 · `R-006` · `DifficultyCurve` (lerp zakresów + fala oddechu z clampem, także po pełnej skali), `RoundParams` + sealed `FlareSchedule`, `fromGameConfig`, 19 testów · decyzje: D-012
- 2026-12-01 · `R-005` · `LayeredConfigRepository` (live z timeoutem → cache → asset, spóźniony live do cache), czytniki RuntimeDeck/asset, cache w prefs, klucz `RUNTIMEDECK_CONFIG_KEY`, 29 nowych testów · decyzje: D-011

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty przy pierwszym buildzie Androida.
- Live config: RuntimeDeck potrzebuje nowych pól `heat` (D-013); na Web `X-API-Key` → preflight CORS, sprawdzić przy R-016 — D-011.
