# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-01_

## ▶ Następny krok
- **Task:** `R-003` — prompty do assetów AI (`docs/ASSET_PROMPTS.md`)
- **Szczegóły:** `docs/ROADMAP.md` → `### R-003`
- **W toku / przerwane:** —
- **Otwarte pytania do użytkownika:** —

## ⏭ Kolejka (max 5, kolejność = priorytet)
- `R-004` GameConfig + walidacja + lokalny JSON
- `R-005` Repozytoria configu live → cache → asset (API: `docs/runtimedeckAPi.txt`)
- `R-006` DifficultyCurve
- `R-007` HeatField + Flare-Upy
- `R-008` SausageCookModel + RoundRules

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-01 · `R-002` · Scaffold Flutter (web+android), zależności przypięte, ścisły lint, `AppEnv`, smoke test, CI analyze+test · decyzje: D-008
- 2026-12-01 · `R-001` · Roadmapa S1–S8 (R-002…R-028), kolejka, scope: Web+Android, audio, firmware · decyzje: D-004…D-007
- 2026-12-01 · `R-000` · Workflow Claude: git, hooki (granice warstw + analyze), skille `/task-start` `/task-done`, STATUS/ROADMAP/DECISIONS · decyzje: D-001…D-003

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008.
- APK jeszcze nie budowany — `minSdk` pod `universal_ble`/`sensors_plus` może wymagać korekty przy pierwszym buildzie Androida.
