# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-02_

## ▶ Następny krok
- **Task:** `R-024` — Juice UI + haptyka + LED (etap S7)
- **Szczegóły:** `docs/ROADMAP.md` → `### R-024`
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika (PRZYPOMNIJ na starcie sesji):** playtest ostrego tłuszczu (R-033: zapłon 1.25 → 1.0 s, ×3.0 → ×3.5, cap 6.5) — czy panika jest właściwa; ewentualne `required` dla `RoundParams.grease` (sugestia review, D-036).
- **Kierunek wyglądu:** mockup `art_src/look-reference.png` (9:16); żar = shader `coal_bed.frag` (strojenie w `CoalShaderTuning`); iskry proceduralne i ogień = `SparkParticles`/`VfxParticles` (strojenie w `juice`, wygląd w `VfxLook`); fioletowy glif współrzędnych sprite'ów parówki w F3 — do decyzji (`debugCoordinatesPrecision = null`).

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-024` — Juice UI + haptyka + LED

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-02 · `R-033` · kapiący tłuszcz: `GreaseField` (paliwo pod stojącą parówką → zapłon → ogień, wypalenie 1.5 s po odjeździe, plama przeżywa parówkę, `restart` czyści) mnożony w `HeatField` z capem `min(flare·grease, 6.5)`, siła lerp po `d` (zapłon 1.25 → 1.0 s, ×3.0 → ×3.5), `GreaseIgnited` → błysk + iskry + shake, płomienie nad płonącymi komórkami; sekcja `grease` + 3 pola `juice` · ~54 nowe testy · decyzje: D-036
- 2026-12-02 · `R-032` · losowe okno wysmażenia: `windowBounds` [0.65, 0.90] + pasma szerokości 21–25% → 4–9% (walidacja krzyżowa), `DifficultyCurve` losuje szerokość → pozycję z `Random` wspólnego z `HeatField` (seed = replay), spec §2.5/§4.1 zaktualizowany · testy okna przepisane za zgodą + ~15 nowych · decyzje: D-035
- 2026-12-02 · `R-023` · juice: `JuiceDirector` (event → `VfxCue`) + `VfxManager` w budżecie cząsteczek (para/dym/ogień ze stanu), iskry proceduralne (smugi + błysk, `spark_sheet` usunięty), shake (`CameraShaker`), hitstop na `GrillWorld`, squash lotu, złoty połysk, pochylenie od `vx`; porażka = `RunEnding` przez `round.failRevealSec` 1 s (parówka płonie), węgle żyją w `Failed`; sekcja `juice` w configu · ~110 nowych testów · decyzje: D-033
- 2026-12-02 · `R-021` · trwały Best Score: `BestScoreBook` (werdykt w pamięci, zapis w tle tylko przy poprawie, remis ≠ rekord) + `LocalScoreRepository` (prefs, uszkodzone → 0), rekord liczy `AppFlowPresenter`, „BEST n” w menu, badge NEW RECORD! w podsumowaniu; wszystkie napisy UI w `UiStrings` · 28 nowych testów · decyzje: D-032
- 2026-12-02 · `R-020` · overlaye menu/podsumowania/HUD w `Stack` na stanach presenterów (`ScreenBindings`), przyciski dotykowe tylko przy wirtualnym wejściu, blokada retry `round.retryLockSec` 0.25 s, `VirtualTiltMixer` (klawiatura + dotyk), precache UI, `UiPalette` · 33 nowe testy · decyzje: D-031

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008; `dart format` przeformatowuje też niezmienione fragmenty starszych plików — formatuj tylko nowe pliki, resztę sprawdzaj w diffie — D-029.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty; shader żaru (~14 próbek/piksel) niesprawdzony na Androidzie — D-027.
- Live config: w RuntimeDeck wklej pełny `assets/config/grill_config.json` (= §4.1; od R-033 m.in. sekcja `grease` i `juice.grease*`) — brak pola = odrzucenie i fallback do assetu; na Web `X-API-Key` → preflight CORS nieprzetestowany — D-011, D-035, D-036.
