# ROADMAP / Backlog techniczny

> **Nie czytaj całego pliku.** Szukaj konkretnego wpisu: `Grep "^### R-0NN" -A 20`.
> Status: `[ ]` do zrobienia · `[~]` w toku · `[x]` zrobione · `[-]` porzucone (z odnośnikiem do D-xxx).
> Kolejność wykonania ustala `STATUS.md`, nie numeracja (prace nie zawsze idą po kolei).

## Format wpisu
```
### R-0NN [ ] Krótka nazwa — Etap SX
- **Cel:** 1 zdanie, co ma działać po tasku.
- **Spec:** PROJECT_SPEC.md §x.y (tylko te sekcje czytamy)
- **Pliki:** lib/... , test/...
- **Zależy od:** R-0MM (opcjonalnie)
- **DoD:** konkretne, sprawdzalne kryteria (testy, analyze, zachowanie w grze)
- **Decyzje:** D-0xx (jeśli dotyczy)
```

## Etap S0 — Workflow i planowanie

### R-000 [x] Konfiguracja workflow Claude Code — Etap S0
- **Cel:** trwały stan prac między sesjami, hooki jakości, skille taskowe.
- **Pliki:** CLAUDE.md, STATUS.md, docs/*, .claude/**
- **DoD:** hooki przetestowane na przykładowym pakiecie; `git init`.
- **Decyzje:** D-001, D-002, D-003

### R-001 [ ] Ułożenie roadmapy technicznej — Etap S0
- **Cel:** rozpisać etapy S1+ na taski R-0NN (~100–250 linii diffu każdy) w tym pliku i ustawić kolejkę w STATUS.md.
- **Spec:** PROJECT_SPEC.md całość (jednorazowo).
- **DoD:** każdy task ma Cel/Spec/Pliki/DoD; pierwszy task S1 = scaffold Fluttera + `analysis_options.yaml` + CI szkic.
