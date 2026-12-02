# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-02_

## ▶ Następny krok
- **Task:** `R-019` — Presentery Menu / HUD / Summary + przepływ AppState
- **Szczegóły:** `docs/ROADMAP.md` → `### R-019` (uwagi z R-018: usunąć tymczasowy retry Push-em, `_canRoll` do core)
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika (PRZYPOMNIJ na starcie sesji):** —
- **Kierunek wyglądu:** mockup `art_src/look-reference.png` (9:16); żar = shader `coal_bed.frag` (strojenie w `CoalShaderTuning`); iskry proceduralnie w R-023; fioletowy glif współrzędnych sprite'ów parówki w F3 — do decyzji (`debugCoordinatesPrecision = null`).

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-020` Overlaye + kontrolki ekranowe
- `R-021` Best Score
- `R-023` VFX / juice (cząsteczki, shake, hitstop)

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-02 · `R-018` · pakowanie = przelot parówki (malejąc) do licznika streak w prawym górnym rogu (`StreakCounterComponent`, ikonka bułka+parówka, pop po dolocie), lot jako osobny `SausageFlightComponent`, `pack()`/`respawn()` ciała, tymczasowy retry Push-em w `Failed`, wspólny `SausageSpritesComponent`; bułka nad parówką odrzucona (za mała) · 17 nowych testów (`StreakCounterLayout`) · decyzje: D-028
- 2026-12-02 · `R-029` · żar = shader `coal_bed.frag` na `coals_burning.jpg` (szczeliny wg pola ciepła bez pasów, oddychanie szumem, poświata, telegraph narastający z pulsem, active = płomienie), uniformy w czystym Darcie + test zgodności z `.frag`, usunięte stare assety; parówka 0.09 i naprawa jednostek szerokości (`sausageHalfWidthX/M`) · 22 nowe testy (6 starych usuniętych za zgodą) · decyzje: D-027
- 2026-12-02 · `R-030` · kadr 9:16 na każdej platformie (`GameFrame` w `lib/app`, tło `#101010`, także `web/`), nowy ruszt 9:16 wypełnia widok (`GrateLayout`, kamera = sprite, rama na `y = 0`), §2.1 specu, 12 nowych testów (w tym wymiary PNG) · decyzje: D-026
- 2026-12-01 · `R-017` · gra tyka `RunSession` (kolejność D-019, damping z `session.params` na `SausageSpawned`), `CoalBedComponent` (16× `flame_glow` + `BlendMode.plus`, telegraph mruga, active świeci), cross-fade raw/cooked/burnt, debug-tekst F3, `view_mapping.dart` (czysty Dart), wąskie `InputSnapshotReader`/`LoopDriven`, `RunSession.sausageHeat` · 20 nowych testów · decyzje: D-025
- 2026-12-01 · `R-016` · `AppBootstrap` (config → input → gra, `http.Client` do `dispose`), `ActiveInputRouter` (core), `HotdogForgeGame` (clamp `dt`, klawiatura → `VirtualInputSink`, F3 debug), parówka-kapsuła 1 kg tylko w X, bandy na ramie rusztu, `ArtMetrics`, pola `physics.grillWidthM`/`maxFrameDtSec`, `sausageHalfWidthNorm` 0.03; po review: `router.take()` czyści stan po zmianie źródła, `KeyboardControls` (tylko klawisze gry, fokus), `clampFrameDt`, odporny `dispose` · 43 nowe testy · decyzje: D-024

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty; shader żaru (~14 próbek/piksel) niesprawdzony na Androidzie — D-027.
- Live config: w RuntimeDeck wklej pełny JSON z §4.1 (m.in. nowe `physics.grillWidthM`/`maxFrameDtSec`, `sausageHalfWidthNorm` 0.09); na Web `X-API-Key` → preflight CORS — nieprzetestowane, sprawdzić przed releasem — D-011, D-024, D-027.
