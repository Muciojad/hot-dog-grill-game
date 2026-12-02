# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-02_

## ▶ Następny krok
- **Task:** `R-032` — losowe, zwężające się okno wysmażenia (etap S6.5 balansu, D-034)
- **Szczegóły:** `docs/ROADMAP.md` → `### R-032` (okno w `[0.65, 0.90]`, szerokość 21–25% → 4–9%, `Random` w `DifficultyCurve`; przepisanie testów okna wymaga zgody użytkownika na starcie R-032)
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika (PRZYPOMNIJ na starcie sesji):** —
- **Kierunek wyglądu:** mockup `art_src/look-reference.png` (9:16); żar = shader `coal_bed.frag` (strojenie w `CoalShaderTuning`); iskry proceduralne i ogień = `SparkParticles`/`VfxParticles` (strojenie w `juice`, wygląd w `VfxLook`); fioletowy glif współrzędnych sprite'ów parówki w F3 — do decyzji (`debugCoordinatesPrecision = null`).

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-033` — kapiący tłuszcz: płonąca plama pod stojącą parówką (D-034)
- `R-024` — Juice UI + haptyka + LED

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-02 · `R-023` · juice: `JuiceDirector` (event → `VfxCue`) + `VfxManager` w budżecie cząsteczek (para/dym/ogień ze stanu), iskry proceduralne (smugi + błysk, `spark_sheet` usunięty), shake (`CameraShaker`), hitstop na `GrillWorld`, squash lotu, złoty połysk, pochylenie od `vx`; porażka = `RunEnding` przez `round.failRevealSec` 1 s (parówka płonie), węgle żyją w `Failed`; sekcja `juice` w configu · ~110 nowych testów · decyzje: D-033
- 2026-12-02 · `R-021` · trwały Best Score: `BestScoreBook` (werdykt w pamięci, zapis w tle tylko przy poprawie, remis ≠ rekord) + `LocalScoreRepository` (prefs, uszkodzone → 0), rekord liczy `AppFlowPresenter`, „BEST n” w menu, badge NEW RECORD! w podsumowaniu; wszystkie napisy UI w `UiStrings` · 28 nowych testów · decyzje: D-032
- 2026-12-02 · `R-020` · overlaye menu/podsumowania/HUD w `Stack` na stanach presenterów (`ScreenBindings`), przyciski dotykowe tylko przy wirtualnym wejściu, blokada retry `round.retryLockSec` 0.25 s, `VirtualTiltMixer` (klawiatura + dotyk), precache UI, `UiPalette` · 33 nowe testy · decyzje: D-031
- 2026-12-02 · `R-019` · presentery `AppFlow`/`Menu`/`Hud`/`Summary` (`ValueNotifier`, czysty foundation), gra tyka sesję tylko gdy `RunHost.isRunning` (Push w menu = PLAY + `lock()`, w podsumowaniu = retry), obserwatorzy `RunObserver` po ticku, `RoundState.allowsRolling`, `BleLinkStatus` → core, usunięty tymczasowy retry; hook blokuje `material_ui` w presenterach · 39 nowych testów · decyzje: D-030
- 2026-12-02 · `R-031` · UI kit + układ wg mockupu: kadr = pole gry 70% (metalowa rama 9-slice w świecie, ruszt/węgle przycięte do otworu) + stały panel 30% (płyta 15:8, pasek wysmażenia, przełącznik dźwięku, przyciski dotykowe → `VirtualInputSink`), timer i tło licznika streak; HUD na stałych `HudPreview` do R-020 · 49 nowych testów · decyzje: D-029

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008; `dart format` przeformatowuje też niezmienione fragmenty starszych plików — formatuj tylko nowe pliki, resztę sprawdzaj w diffie — D-029.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty; shader żaru (~14 próbek/piksel) niesprawdzony na Androidzie — D-027.
- Live config: w RuntimeDeck wklej pełny JSON z §4.1 (m.in. `physics.grillWidthM`/`maxFrameDtSec`, `sausageHalfWidthNorm` 0.09, nowe `round.retryLockSec`/`failRevealSec` i sekcja `juice`); na Web `X-API-Key` → preflight CORS — nieprzetestowane, sprawdzić przed releasem — D-011, D-024, D-027, D-033.
