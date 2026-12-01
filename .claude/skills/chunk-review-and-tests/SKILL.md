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
1. Uruchom `git add -N .`, potem `git diff` i `git status --short` — bez `add -N` nowe pliki są niewidoczne w diffie.
2. **Sprawdzenie integralności testów:** zweryfikuj każdy zmieniony plik w `test/`. Jeśli jakakolwiek asercja została osłabiona lub zmieniona pod kod produkcyjny — **oznacz to jako BLOCKER** i natychmiast zgłoś użytkownikowi.
3. **Równoległy review subagentów:** uruchom równolegle subagentów:
   - `arch-reviewer` (audyt SOLID, warstw, wzorców, data-driven),
   - `test-and-bug-reviewer` (audyt jakości testów, luk w edge case'ach i błędów runtime).
   Przekaż obu subagentom: ID taska (`R-0NN`) + 1-zdaniowy cel, **pełną listę zmienionych i nowych plików** oraz uzgodnione edge case'y z FAZY A (nie mają historii rozmowy).
4. Zbierz wyniki w jedną zwięzłą checklistę podzieloną na:
   - `BLOCKERS` (do naprawy natychmiast),
   - `SUGGESTIONS` (decyzja użytkownika: poprawiamy czy odrzucamy),
   - `DECISIONS` — czy coś z chunku kwalifikuje się na wpis `D-0NN` (zapis stanu i commit robi `/task-done`).