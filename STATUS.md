# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-01_

## ▶ Następny krok
- **Task:** `R-006` — DifficultyCurve
- **Szczegóły:** `docs/ROADMAP.md` → `### R-006`
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika:** R-006: tabela §2.5 vs lerp zakresów §4.1 — keyframes czy lerp? (uwaga w ROADMAP)

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-007` HeatField + Flare-Upy
- `R-008` SausageCookModel + RoundRules
- `R-009` Maszyny stanów App/Round
- `R-010` RunSession + zdarzenia domenowe

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-01 · `R-005` · `LayeredConfigRepository` (live z timeoutem → cache → asset, spóźniony live do cache), czytniki RuntimeDeck/asset, cache w prefs, klucz `RUNTIMEDECK_CONFIG_KEY`, 29 nowych testów · decyzje: D-011
- 2026-12-01 · `R-004` · `GameConfig` (4 sekcje jako `part`), sealed `ConfigError` (5 rodzajów, path), fail-fast, reguły krzyżowe + anti-cheat, asset `grill_config.json`, 83 testy · decyzje: D-010
- 2026-12-01 · `R-003` · `docs/ASSET_PROMPTS.md`: Style Bible, paleta, prompty dla 10 assetów, procedura sylwetki parówki, sprite sheet iskry, postprocessing; `assets.txt` + `spark_sheet`, `burst_star` · decyzje: D-009
- 2026-12-01 · `R-002` · Scaffold Flutter (web+android), zależności przypięte, ścisły lint, `AppEnv`, smoke test, CI analyze+test · decyzje: D-008
- 2026-12-01 · `R-001` · Roadmapa S1–S8 (R-002…R-028), kolejka, scope: Web+Android, audio, firmware · decyzje: D-004…D-007

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty przy pierwszym buildzie Androida.
- Live config na Web: `X-API-Key` → preflight CORS; sprawdzić ręcznie w Chrome przy R-016 — D-011.
