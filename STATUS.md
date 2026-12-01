# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-01_

## ▶ Następny krok
- **Task:** `R-005` — Repozytoria configu live → cache → asset
- **Szczegóły:** `docs/ROADMAP.md` → `### R-005` (API: `docs/runtimedeckAPi.txt`)
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika:** R-006: tabela §2.5 vs lerp zakresów §4.1 — keyframes czy lerp? (uwaga w ROADMAP)

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-006` DifficultyCurve
- `R-007` HeatField + Flare-Upy
- `R-008` SausageCookModel + RoundRules
- `R-009` Maszyny stanów App/Round

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-01 · `R-004` · `GameConfig` (4 sekcje jako `part`), sealed `ConfigError` (5 rodzajów, path), fail-fast, reguły krzyżowe + anti-cheat, asset `grill_config.json`, 83 testy · decyzje: D-010
- 2026-12-01 · `R-003` · `docs/ASSET_PROMPTS.md`: Style Bible, paleta, prompty dla 10 assetów, procedura sylwetki parówki, sprite sheet iskry, postprocessing; `assets.txt` + `spark_sheet`, `burst_star` · decyzje: D-009
- 2026-12-01 · `R-002` · Scaffold Flutter (web+android), zależności przypięte, ścisły lint, `AppEnv`, smoke test, CI analyze+test · decyzje: D-008
- 2026-12-01 · `R-001` · Roadmapa S1–S8 (R-002…R-028), kolejka, scope: Web+Android, audio, firmware · decyzje: D-004…D-007
- 2026-12-01 · `R-000` · Workflow Claude: git, hooki (granice warstw + analyze), skille `/task-start` `/task-done`, STATUS/ROADMAP/DECISIONS · decyzje: D-001…D-003

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty przy pierwszym buildzie Androida.
- `GameConfig.fromJson` wymaga `Map<String, Object?>` — surowy tekst (cache, HTTP) zawsze przez `GameConfig.parse` — D-010.
