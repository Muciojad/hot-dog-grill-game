# DECISIONS — kluczowe decyzje, zmiany i uwagi

> **Czytaj tylko w razie potrzeby** (task wskazuje `D-xxx`, dotykasz obszaru z tagiem, coś jest niejasne / wydaje się sprzeczne ze specyfikacją).
> Najpierw przejrzyj **Indeks**, potem `Grep "^### D-0NN" -A 8` — nie czytaj całego pliku.
> Wpisy są append-only. Zmiana decyzji = nowy wpis z `Zastępuje: D-xxx` + dopisek `(zastąpione przez D-yyy)` w indeksie.
> Tagi: `[workflow] [arch] [config] [sim] [physics] [ble] [anticheat] [ui] [ci] [spec-change] [gotcha]`

## Indeks
| ID | Data | Tagi | Tytuł |
| :-- | :-- | :-- | :-- |
| D-001 | 2026-12-01 | [workflow] | Stan prac w STATUS / ROADMAP / DECISIONS, cykl `/task-start` → `/task-done` → `/clear` |
| D-002 | 2026-12-01 | [workflow] [arch] | Hooki: twarde granice warstw po edycji, miękki analyze, pełny `--fatal-infos` na Stop |
| D-003 | 2026-12-01 | [spec-change] | `ProjectOverview.md` → `PROJECT_SPEC.md`, naprawiony blok kodu, sekcja §5 |

## Wpisy

### D-001 · 2026-12-01 · [workflow] Trwały stan prac
- **Kontekst:** praca w krótkich sesjach z `/clear` między taskami; kolejność tasków nie zawsze liniowa.
- **Decyzja:** `STATUS.md` (zawsze w kontekście, krótki) + `docs/ROADMAP.md` (wpisy R-0NN, czytane punktowo) + ten plik (czytany tylko gdy trzeba). Skill `/task-done` aktualizuje wszystkie trzy i kończy przypomnieniem o `/clear`.
- **Konsekwencje:** historia starsza niż 5 tasków żyje w `git log`; każda istotna decyzja/odstępstwo od specyfikacji musi trafić tutaj.

### D-002 · 2026-12-01 · [workflow] [arch] Hooki jakości
- **Decyzja:** PostToolUse: biała lista importów dla `lib/core` + `lib/config` (tylko `dart:async|collection|convert|core|math|typed_data`, pakiety `meta`, `collection`), zakaz widgetów/Flame/`game`/`overlays`/`infrastructure` w presenterach, zakaz `infrastructure` w `game`/`ui` → exit 2. Errory `dart analyze` pliku jako miękki kontekst. Stop: pełne `dart analyze --fatal-infos` gdy zmienione `.dart` (cache w `.claude/.cache/`).
- **Konsekwencje:** nowy pakiet w czystej warstwie wymaga dopisania do `_pureAllowedPackages` w hooku + wpisu tutaj. Hook nie widzi plików zapisanych przez Bash/PowerShell — edytuj kod `Edit`/`Write`.

### D-003 · 2026-12-01 · [spec-change] Plik specyfikacji
- **Decyzja:** zmiana nazwy na `PROJECT_SPEC.md`; zamknięty niedomknięty blok ```json w §4.1; drzewo katalogów jako §5 w bloku `text`.
- **Uwaga:** tytuł specyfikacji wspomina „Claude Workflow”, ale takiej sekcji brak — workflow żyje w CLAUDE.md i tym pliku.
