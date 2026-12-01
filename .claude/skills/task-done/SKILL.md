---
name: task-done
description: Use when a task/chunk is finished or the session must stop mid-task (/task-done). Verifies, reviews, records progress in STATUS.md / ROADMAP / DECISIONS, proposes a commit, and ends with a /clear reminder so the next session starts clean.
---

# /task-done — domknięcie taska i zapis stanu

## 1. Weryfikacja (jeśli istnieje `pubspec.yaml`)
- `dart analyze --fatal-infos` i `flutter test`. Raportuj wynik uczciwie — nie oznaczaj taska jako zrobionego, gdy coś pada.
- Jeśli task zmieniał kod produkcyjny i FAZA B `chunk-review-and-tests` jeszcze nie była uruchomiona w tym tasku — uruchom ją teraz. BLOCKERS naprawiamy przed zapisem stanu.

## 2. Zapis stanu (zawsze — także przy przerwaniu w połowie)
**`docs/ROADMAP.md`** — wpis taska: `[~]` → `[x]` (lub zostaw `[~]` gdy przerwany). Nowe zadania odkryte w trakcie → nowe wpisy `R-0NN [ ]` w pełnym formacie.

**`STATUS.md`** — trzymaj limity sekcji, plik ma być krótki:
- **Ostatnio zrobione:** dopisz na górę `data · R-0NN · co faktycznie zrobiono (1 linia) · decyzje: D-xxx`; usuń wpisy ponad 5 (są w `git log`).
- **W toku / przerwane:** wyczyść albo (przy przerwaniu) opisz dokładnie: co gotowe, co dalej, które testy padają.
- **Następny krok:** kolejny task z Kolejki; jeśli nie jest oczywisty — zapytaj użytkownika. Zaktualizuj Kolejkę (max 5).
- **Aktywne pułapki:** max 3 linie; nieaktualne usuń (ich kontekst i tak jest w DECISIONS).
- Data „Ostatnia aktualizacja”.

**`docs/DECISIONS.md`** — dopisz wpis `D-0NN` (+ wiersz w Indeksie) TYLKO gdy w tasku:
- podjęto decyzję architektoniczną / zmieniono kontrakt interfejsu w `lib/core` lub `GameConfig`,
- odstąpiono od `PROJECT_SPEC.md` (tag `[spec-change]`; samą specyfikację zmieniaj tylko za zgodą użytkownika),
- odkryto pułapkę wartą zapamiętania (`[gotcha]`).
Format: Kontekst / Decyzja / Konsekwencje, max ~6 linii.

## 3. Commit
Pokaż `git status --short` i proponowany komunikat: krótki, opisowy, jedna linia po angielsku (np. `implemented input interface contract`), **bez** stopek typu `Co-Authored-By: Claude…` (zasada użytkownika, nadpisuje domyślną atrybucję). Commituj po potwierdzeniu użytkownika (albo od razu, jeśli w tej sesji wprost kazał commitować po taskach). Nigdy nie dodawaj `env.json`.

## 4. Zakończenie — zawsze tym blokiem
```
✅ R-0NN — <zrobione | przerwane>. Stan zapisany w STATUS.md.
Następny: R-0MM — <nazwa>.
👉 Zalecane: /clear, potem /task-start
```
Jeśli następny task jest ściśle powiązany i obecny kontekst jest mały, możesz zamiast tego zasugerować kontynuację bez `/clear` — powiedz to jednym zdaniem.
