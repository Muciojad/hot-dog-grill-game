---
name: task-start
description: Use at the start of a session or task (/task-start [R-0NN]) to pick the next task from STATUS.md, load ONLY its roadmap entry and the spec/decision sections it references, and set up test-first planning.
---

# /task-start — wejście w task z minimalnym kontekstem

`STATUS.md` jest już w kontekście (import w CLAUDE.md) — nie czytaj go ponownie.

1. **Wybór taska:** argument użytkownika (`R-0NN`) ma pierwszeństwo; inaczej „W toku / przerwane” ze STATUS, a jeśli puste — „Następny krok”. Jeśli wybór jest niejednoznaczny, zapytaj jednym pytaniem.
2. **Wpis z roadmapy:** `Grep "^### R-0NN" -A 20 docs/ROADMAP.md` — tylko ten wpis, nie cały plik.
3. **Kontekst punktowy:**
   - `PROJECT_SPEC.md` — tylko sekcje z pola **Spec** (Grep po nagłówku `### 2.3.` itd. z `-A`).
   - `docs/DECISIONS.md` — tylko gdy wpis wymienia `D-xxx` albo task dotyka obszaru, którego tag widnieje w Indeksie (czytaj Indeks + konkretne wpisy, nie całość).
   - Istniejący kod: tylko pliki z pola **Pliki** i ich bezpośrednie zależności.
4. **Oznacz start:** w `docs/ROADMAP.md` zmień `[ ]` → `[~]`; w `STATUS.md` ustaw „W toku / przerwane: `R-0NN` — <1 zdanie>”.
5. **Planowanie:**
   - Task z logiką (`lib/core`, `lib/config`, parser, anti-cheat): uruchom FAZĘ A skilla `chunk-review-and-tests` (sketchy-testy + edge case'y od użytkownika).
   - Większa zmiana: przedstaw plan (klasy, interfejsy, pliki, edge case'y) i poczekaj na akceptację, zanim napiszesz kod.
   - Trywialny task (config, docs, drobna poprawka): krótko powiedz, co zrobisz, i działaj.
6. Podsumuj w 3–5 liniach: task, cel/DoD, które sekcje wczytano, plan.
