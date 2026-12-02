# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-02_

## ▶ Następny krok
- **Task:** `R-034` — Gra: profil BLE Triki + przycisk „Connect controller” na Web (etap S8, D-039)
- **Szczegóły:** `docs/ROADMAP.md` → `### R-034`; osie Triki-mimic zmierzone w `firmware/README.md` (D-040)
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika (PRZYPOMNIJ na starcie sesji):** źródła/licencje dźwięków do `assets/audio/CREDITS.md` (TODO); odsłuch R-025 (balans dripa, głośność flary, przerwa między utworami) i audio na Androidzie niesprawdzone; playtest ostrego tłuszczu (R-033: zapłon 1.25 → 1.0 s, ×3.0 → ×3.5, cap 6.5) — czy panika jest właściwa; ewentualne `required` dla `RoundParams.grease` (sugestia review, D-036); playtest R-024 — czy pulsowanie paska/timera, wejście podsumowania i progi danger (2.5× ciepła, 1.5 s) dobrze się czują; wibracje Android niesprawdzone na sprzęcie.
- **Kierunek wyglądu:** mockup `art_src/look-reference.png` (9:16); żar = shader `coal_bed.frag` (strojenie w `CoalShaderTuning`); iskry proceduralne i ogień = `SparkParticles`/`VfxParticles` (strojenie w `juice`, wygląd w `VfxLook`); fioletowy glif współrzędnych sprite'ów parówki w F3 — do decyzji (`debugCoordinatesPrecision = null`).

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-034` — Gra: profil BLE Triki + przycisk „Connect controller” na Web
- `R-035` — Usunięcie Anti-Cheat z configu i specu
- `R-027` — CI/CD: Web → GitHub Pages (+ APK opcjonalnie) + README

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-02 · `R-028` · firmware `firmware/` (PlatformIO, NimBLE): Atom Matrix jako `Triki-M5`, NUS, streaming po komendzie startowej, ramki `22 00` ~100 Hz w skali Triki, LED `F0`+stan, powrót do advertisingu; IMU BMI270 przez M5Unified, LED przez FastLED, komendy RX też jako tekst hex, logi Serial; przetestowane na sprzęcie (nRF Connect) · decyzje: D-040
- 2026-12-02 · `R-036` · UI pass wg mockupów `art_src/ui-screens/`: start i fail na pełnym ekranie (ramka `field_frame` + scrim zakrywający panel, HUD ukryty poza rundą), font Rubik (OFL, `assets/fonts/`), `StrokedText`/`GrillButton`/`HighlightedText`/`FramedScreen`, teksty po polsku; bez nowych testów (widoki), 3 testy widoków dopasowane za zgodą
- 2026-12-02 · `R-025` · audio: `flame_audio`, MP3 z `art_src/sfx-raw` (`tool/prepare_audio.sh`, drip w 5 wariantach pitchu ±10%), `SfxCuer` (flara/zapłon z odstępem, spalenie, ding przy dolocie, drip ∝ ciepło), pierścień 3 głosów na dźwięk, playlista 1→2→pętla od pierwszego gestu (też menu, pauza w tle, ponowienie po odmowie przeglądarki), mute zapisywany w prefs; sekcja `audio` w configu · ~46 nowych testów (playlista/mute/config) · decyzje: D-038
- 2026-12-02 · `R-024` · LED kontrolera (`FeedbackPolicy`: idle/cooking/sweetSpot/danger, okno wygrywa z danger) wysyłany przez `ControllerFeedbackPresenter` → `ActiveInputRouter.sendFeedback` tylko przy zmianie stanu/wejścia, zapisy szeregowane; haptyka Android z eventów (nie przy BLE); pulsujące okno i strefa spalenia na pasku, timer przy końcu czasu, wejście podsumowania + przygaszone RETRY w blokadzie; sekcja `feedback` w configu · ~45 nowych testów · decyzje: D-037
- 2026-12-02 · `R-033` · kapiący tłuszcz: `GreaseField` (paliwo pod stojącą parówką → zapłon → ogień, wypalenie 1.5 s po odjeździe, plama przeżywa parówkę, `restart` czyści) mnożony w `HeatField` z capem `min(flare·grease, 6.5)`, siła lerp po `d` (zapłon 1.25 → 1.0 s, ×3.0 → ×3.5), `GreaseIgnited` → błysk + iskry + shake, płomienie nad płonącymi komórkami; sekcja `grease` + 3 pola `juice` · ~54 nowe testy · decyzje: D-036

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008; `dart format` przeformatowuje też niezmienione fragmenty starszych plików — formatuj tylko nowe pliki, resztę sprawdzaj w diffie — D-029.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty; shader żaru (~14 próbek/piksel) niesprawdzony na Androidzie — D-027.
- Live config: w RuntimeDeck wklej pełny `assets/config/grill_config.json` (= §4.1; od R-025 m.in. sekcje `grease`, `feedback`, `audio`) — brak pola = odrzucenie i fallback do assetu; na Web `X-API-Key` → preflight CORS nieprzetestowany — D-011, D-036, D-037, D-038.
