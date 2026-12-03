# STATUS — Hot-Dog Grill Rush
<!-- Plik ładowany w KAŻDEJ sesji (@ w CLAUDE.md) — trzymaj go krótkim (< ~40 linii).
     Aktualizuje go skill /task-done. Szczegóły: docs/ROADMAP.md (zadania), docs/DECISIONS.md (decyzje). -->
_Ostatnia aktualizacja: 2026-12-03_

## ▶ Następny krok
- **Task:** gra live na https://muciojad.github.io/hot-dog-grill-game/, playtesty zamknięte. Brak obowiązkowych tasków. Opcjonalnie: R-043 (refaktory), R-044 (audio), R-045 (test z oryginalnym Triki).
- **W toku / przerwane:** —
- **Kierunek wyglądu:** mockup `art_src/look-reference.png` (9:16); żar = shader `coal_bed.frag` z wypieczoną poświatą i szumem (strojenie w `CoalShaderTuning`); cząsteczki = `ParticlePool` + `VfxLayer` (strojenie w `juice`, wygląd w `VfxLook`).

## ⏭ Kolejka (max 5, kolejność = priorytet)
- (opcjonalne) R-043 · R-044 · R-045

## ✅ Ostatnio zrobione (max 5, najnowsze na górze; starsze → `git log`)
- 2026-12-03 · `R-042` · favicon + ikony PWA z hot-doga, tytuł karty; ekran ładowania nad ramką 9:16 (poświata bez cięcia na desktopie); wake lock od załadowania + przy każdym geście; etykieta „Szarpnij w górę”; „—” → „-” w README · 1 nowy test · decyzje: D-049
- 2026-12-03 · `R-027` · `ci_deploy.yml` (format/analyze/test na `master`/`dev`/PR; build Web z Secrets + deploy Pages tylko z `master`), stary `ci.yml` usunięty; jednorazowy `dart format` całego `lib`/`test`; README po angielsku; bez APK i CREDITS · decyzje: D-048
- 2026-12-03 · `R-035` · usunięte `AntiCheatConfig`, sekcja `antiCheat` (JSON, §4.1) i wzmianki w §1/§2.6/§5; reguła `pushCooldownMs` vs kadencja zniesiona; stary live config z `antiCheat` nadal parsowany (test) · decyzje: D-047
- 2026-12-03 · `R-039` · despill zielonej obwódki `sausage_raw/cooked/burnt.png` krokiem `despill()` w `tool/postprocess_assets.py` (wycięcie słabej zieleni + clamp G w pasie 2 px), `--only food`, ruszt ze źródła `grill_grate_9-16.png`; rozmiary i pivot bez zmian, 0 zielonych pikseli; porównanie przed/po na ciemnym i jasnym tle · decyzje: D-046
- 2026-12-03 · `R-040` · ekran ładowania od `runApp` (tytuł, pasek 9-slice z %, fade 0.4 s, czerwony błąd + log), blokuje tapy i fokus; gotowość z kroków bootstrapu, precache UI, `game.loaded`/`game.warmedUp` (VFX + tekstury, 12 klatek, Future zamiast licznika) i rozgrzewki podsumowania „Spalona” · bez nowych testów (decyzja użytkownika) · decyzje: D-045

## ⚠ Aktywne pułapki (max 3 jednolinijkowe; pełny kontekst → DECISIONS)
- Material importuj z `package:material_ui/material_ui.dart` (Flutter 3.50), nie z `flutter/material.dart` — D-008; cały kod sformatowany, CI blokuje niesformatowany — przed commitem `dart format lib test` — D-048.
- Live config: w RuntimeDeck wklej pełny `assets/config/grill_config.json` (= §4.1, od R-035 bez `antiCheat`; m.in. sekcje `grease`, `feedback`, `audio`, od R-034 `input.bleTiltAxis`/`bleTiltInverted` bez `bleStaleResyncCount`, od R-038 nowe `difficulty`) — brak pola = odrzucenie i fallback do assetu; CORS na Web działa (D-048) — D-011, D-036, D-038, D-041, D-042, D-047.
