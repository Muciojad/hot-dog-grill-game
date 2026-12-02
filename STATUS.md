# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-02_

## ▶ Następny krok
- **Task:** `R-020` — Overlaye + kontrolki ekranowe
- **Szczegóły:** `docs/ROADMAP.md` → `### R-020` (uwagi z R-019: overlaye renderują `state` presenterów z `AppBootstrap`, `GameScreen` z `HudPreview` → `hud.state`; ryzyko przypadkowego retry seryjnym Pushem)
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika (PRZYPOMNIJ na starcie sesji):** —
- **Kierunek wyglądu:** mockup `art_src/look-reference.png` (9:16); żar = shader `coal_bed.frag` (strojenie w `CoalShaderTuning`); iskry proceduralnie w R-023; fioletowy glif współrzędnych sprite'ów parówki w F3 — do decyzji (`debugCoordinatesPrecision = null`).

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-021` Best Score
- `R-023` VFX / juice (cząsteczki, shake, hitstop)

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-02 · `R-019` · presentery `AppFlow`/`Menu`/`Hud`/`Summary` (`ValueNotifier`, czysty foundation), gra tyka sesję tylko gdy `RunHost.isRunning` (Push w menu = PLAY + `lock()`, w podsumowaniu = retry), obserwatorzy `RunObserver` po ticku, `RoundState.allowsRolling`, `BleLinkStatus` → core, usunięty tymczasowy retry; hook blokuje `material_ui` w presenterach · 39 nowych testów · decyzje: D-030
- 2026-12-02 · `R-031` · UI kit + układ wg mockupu: kadr = pole gry 70% (metalowa rama 9-slice w świecie, ruszt/węgle przycięte do otworu) + stały panel 30% (płyta 15:8, pasek wysmażenia, przełącznik dźwięku, przyciski dotykowe → `VirtualInputSink`), timer i tło licznika streak; HUD na stałych `HudPreview` do R-020 · 49 nowych testów · decyzje: D-029
- 2026-12-02 · `R-018` · pakowanie = przelot parówki (malejąc) do licznika streak w prawym górnym rogu (`StreakCounterComponent`, ikonka bułka+parówka, pop po dolocie), lot jako osobny `SausageFlightComponent`, `pack()`/`respawn()` ciała, tymczasowy retry Push-em w `Failed`, wspólny `SausageSpritesComponent`; bułka nad parówką odrzucona (za mała) · 17 nowych testów (`StreakCounterLayout`) · decyzje: D-028
- 2026-12-02 · `R-029` · żar = shader `coal_bed.frag` na `coals_burning.jpg` (szczeliny wg pola ciepła bez pasów, oddychanie szumem, poświata, telegraph narastający z pulsem, active = płomienie), uniformy w czystym Darcie + test zgodności z `.frag`, usunięte stare assety; parówka 0.09 i naprawa jednostek szerokości (`sausageHalfWidthX/M`) · 22 nowe testy (6 starych usuniętych za zgodą) · decyzje: D-027
- 2026-12-02 · `R-030` · kadr 9:16 na każdej platformie (`GameFrame` w `lib/app`, tło `#101010`, także `web/`), nowy ruszt 9:16 wypełnia widok (`GrateLayout`, kamera = sprite, rama na `y = 0`), §2.1 specu, 12 nowych testów (w tym wymiary PNG) · decyzje: D-026

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008; `dart format` przeformatowuje też niezmienione fragmenty starszych plików — formatuj tylko nowe pliki, resztę sprawdzaj w diffie — D-029.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty; shader żaru (~14 próbek/piksel) niesprawdzony na Androidzie — D-027.
- Live config: w RuntimeDeck wklej pełny JSON z §4.1 (m.in. nowe `physics.grillWidthM`/`maxFrameDtSec`, `sausageHalfWidthNorm` 0.09); na Web `X-API-Key` → preflight CORS — nieprzetestowane, sprawdzić przed releasem — D-011, D-024, D-027.
