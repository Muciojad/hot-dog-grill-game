---
name: chunk-review-and-tests
description: Use before starting a feature chunk to draft sketchy-tests and ask the user for edge cases, AND after finishing a chunk to review git diff against technical standards and run parallel subagent reviews.
---

# Workflow Chunku: Sketchy-Testy + Review Diffu

Ten skill ma dwa tryby działania — dopasuj fazę do momentu pracy:

## FAZA A — PRZED implementacją chunku (Test-First & Edge Cases)
Zanim napiszesz kod produkcyjny dla nowego modułu/chunku:
1. Zidentyfikuj kluczowe inwarianty i napisz krótką listę **sketchy-testów** (szkielet nazw testów + oczekiwany wynik, np. `given_when_then` lub puste/szkicowe `test(...)` w `test/`).
2. Skup się na przypadkach brzegowych (granice `[targetMin, targetMax]`, `dt = 0` i `dt` spike, uszkodzone ramki BLE, próby oszustwa Anti-Cheat, błędny JSON).
3. **Interakcja z użytkownikiem (obowiązkowa):**
   - Jeśli czujesz, że logika może mieć niuanse gameplayowe lub brakuje Ci mocnych przypadków brzegowych — **zatrzymaj się i poproś użytkownika** o dopisanie 2–3 własnych case'ów testowych albo wskazanie, który test chce napisać samodzielnie.
   - Nie przechodź do implementacji, dopóki lista przypadków testowych nie zostanie zaakceptowana.

## FAZA B — PO wygenerowaniu chunku (Review przed commitem)
Po napisaniu kodu i przejściu lokalnego `dart analyze --fatal-infos` oraz `flutter test`:
1. **Zbierz i przefiltruj zmiany (robi to główna sesja, nie subagenci):**
   - `git add -N lib test` (żeby nowe pliki miały liczniki linii), potem `git diff HEAD --stat -- lib test pubspec.yaml assets/config` i `git status --short`.
   - Do review idą tylko: `lib/**/*.dart`, `test/**/*.dart` (bez `*.g.dart`/`*.freezed.dart`), oraz `pubspec.yaml` / `assets/config/*.json`, jeśli się zmieniły. Platformy (`android/`, `web/`…), lockfile, binaria, `docs/` — **nigdy**.
2. **Sprawdzenie integralności testów:** zweryfikuj każdy zmieniony plik w `test/` (`git diff HEAD -- test`). Jeśli jakakolwiek asercja została osłabiona lub zmieniona pod kod produkcyjny — **oznacz to jako BLOCKER** i natychmiast zgłoś użytkownikowi.
3. **Bramka kosztu — dobierz poziom review do rozmiaru zmiany (`.dart` w `lib/`+`test/`):**
   - **0 plików `.dart`** (scaffold, docs, config narzędzi) → bez subagentów; krótka checklista inline.
   - **≤ ~120 linii diffu** → review inline przez główną sesję według checklist z `.claude/agents/*.md` (masz już kontekst — subagent tylko by go odtwarzał).
   - **> ~120 linii** → równoległe subagenty (krok 4).
   - Użytkownik może jawnie zażądać subagentów niezależnie od progu.
4. **Równoległy review subagentów** (tylko gdy bramka pozwala) — każdy dostaje **swoją** listę, nie wspólną:
   - `arch-reviewer` → pliki z `lib/` (+ `pubspec.yaml`/config, jeśli zmienione),
   - `test-and-bug-reviewer` → pliki z `test/` + pliki `lib/` z testowaną logiką (zwykle `lib/core/`, `lib/infrastructure/`).
   W prompcie: ID taska (`R-0NN`) + 1-zdaniowy cel, lista plików z oznaczeniem `nowy`/`zmieniony`, uzgodnione edge case'y z FAZY A (tylko dla test-reviewera) i 1–2 zdania „na co szczególnie patrzeć” (np. „nowa sealed class stanu rundy w `round_state.dart`”). Nie wklejaj diffu do promptu — agent pobierze go sam per plik.
5. Zbierz wyniki w jedną zwięzłą checklistę podzieloną na:
   - `BLOCKERS` (do naprawy natychmiast),
   - `SUGGESTIONS` (decyzja użytkownika: poprawiamy czy odrzucamy),
   - `DECISIONS` — czy coś z chunku kwalifikuje się na wpis `D-0NN` (zapis stanu i commit robi `/task-done`).