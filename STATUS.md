# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-03_

## ▶ Następny krok
- **Task:** `R-037` — Optymalizacja VFX (pula cząsteczek, `drawAtlas`, tańszy żar) — spadek potwierdzony na telefonie: 45–52 FPS w grze, 39 przy ekranie porażki (release, Chrome)
- **Szczegóły:** `docs/ROADMAP.md` → `### R-037`; zacząć od nagrania Performance (zdalne DevTools, CPU vs GPU) i próby z mniejszym `juice.maxParticles`/`burnFlamesPerSec`/`burntSmokeCount`
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika (PRZYPOMNIJ na starcie sesji):** źródła/licencje dźwięków do `assets/audio/CREDITS.md` (TODO); odsłuch R-025 (balans dripa, głośność flary, przerwa między utworami) i audio na Androidzie niesprawdzone; playtest ostrego tłuszczu (R-033: zapłon 1.25 → 1.0 s, ×3.0 → ×3.5, cap 6.5) — czy panika jest właściwa; ewentualne `required` dla `RoundParams.grease` (sugestia review, D-036); playtest R-024 — czy pulsowanie paska/timera, wejście podsumowania i progi danger (2.5× ciepła, 1.5 s) dobrze się czują; wibracje Android niesprawdzone na sprzęcie; playtest R-038 na telefonie (wake lock, mute pod timerem, trudność: mistrz przy #15, start 17–21% / 9.5 s).
- **Kierunek wyglądu:** mockup `art_src/look-reference.png` (9:16); żar = shader `coal_bed.frag` (strojenie w `CoalShaderTuning`); iskry proceduralne i ogień = `SparkParticles`/`VfxParticles` (strojenie w `juice`, wygląd w `VfxLook`); fioletowy glif współrzędnych sprite'ów parówki w F3 — do decyzji (`debugCoordinatesPrecision = null`).

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-037` — Optymalizacja VFX + żaru (spadki FPS na telefonie potwierdzone)
- `R-039` — Sprite'y parówek: usunięcie zielonej poświaty kodowo (skrypt w `tool/`)
- `R-035` — Usunięcie Anti-Cheat z configu i specu
- `R-027` — CI/CD: Web → GitHub Pages (+ APK opcjonalnie) + README

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-03 · `R-038` · Push tylko w rundzie (`RunInputGate`), Enter = PLAY/retry (`RunHost.onConfirmKey`); trudność: mistrz przy #15, okno startowe 17–21%, czas 9.5 s (§2.5/§4.1); wake lock Web od PLAY z ponowieniem przy `visibilitychange` (`ScreenWakeKeeper`, `dart:js_interop`); mute w HUD pod timerem, pasek na pełną szerokość panelu · ~12 nowych testów, 3 wartości configu w testach za zgodą · decyzje: D-042
- 2026-12-02 · `R-034` · gra na protokole Triki: parser `22 00` (2048 LSB/g, 131 LSB/°/s, cięcie po 14 B), czas z przyjścia + lokalny `seqNum` (bez `BleSeqTracker`), oś tiltu `input.bleTiltAxis`/`bleTiltInverted`, skan po prefiksie `Triki` z NUS w optionalServices, komenda startowa z odpowiedzią, LED `F0` tylko `Triki-M5`; przycisk Connect na Web po samym `navigator.bluetooth`; spec §3/§4.1; sprawdzone w Chrome i na telefonie z Triki-mimic · decyzje: D-041
- 2026-12-02 · `R-028` · firmware `firmware/` (PlatformIO, NimBLE): Atom Matrix jako `Triki-M5`, NUS, streaming po komendzie startowej, ramki `22 00` ~100 Hz w skali Triki, LED `F0`+stan, powrót do advertisingu; IMU BMI270 przez M5Unified, LED przez FastLED, komendy RX też jako tekst hex, logi Serial; przetestowane na sprzęcie (nRF Connect) · decyzje: D-040
- 2026-12-02 · `R-036` · UI pass wg mockupów `art_src/ui-screens/`: start i fail na pełnym ekranie (ramka `field_frame` + scrim zakrywający panel, HUD ukryty poza rundą), font Rubik (OFL, `assets/fonts/`), `StrokedText`/`GrillButton`/`HighlightedText`/`FramedScreen`, teksty po polsku; bez nowych testów (widoki), 3 testy widoków dopasowane za zgodą
- 2026-12-02 · `R-025` · audio: `flame_audio`, MP3 z `art_src/sfx-raw` (`tool/prepare_audio.sh`, drip w 5 wariantach pitchu ±10%), `SfxCuer` (flara/zapłon z odstępem, spalenie, ding przy dolocie, drip ∝ ciepło), pierścień 3 głosów na dźwięk, playlista 1→2→pętla od pierwszego gestu (też menu, pauza w tle, ponowienie po odmowie przeglądarki), mute zapisywany w prefs; sekcja `audio` w configu · ~46 nowych testów (playlista/mute/config) · decyzje: D-038

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008; `dart format` przeformatowuje też niezmienione fragmenty starszych plików — formatuj tylko nowe pliki, resztę sprawdzaj w diffie — D-029.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty; shader żaru (~14 próbek/piksel) niesprawdzony na Androidzie — D-027.
- Live config: w RuntimeDeck wklej pełny `assets/config/grill_config.json` (= §4.1; m.in. sekcje `grease`, `feedback`, `audio`, od R-034 `input.bleTiltAxis`/`bleTiltInverted` bez `bleStaleResyncCount`, od R-038 nowe `difficulty`) — brak pola = odrzucenie i fallback do assetu; na Web `X-API-Key` → preflight CORS nieprzetestowany — D-011, D-036, D-038, D-041, D-042.
