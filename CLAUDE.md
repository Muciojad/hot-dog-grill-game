# Hot-Dog Grill Rush — Instrukcje dla Claude Code

Top-down gra zręcznościowa 2D (Flutter + Flame + Forge2D): turlasz parówkę po ruszcie z polem ciepła 1D i Flare-Upami, a gestem `Push` pakujesz ją do bułki w złotym oknie wysmażenia. Sterowanie: kontroler BLE (M5Stack Atom Matrix), fallback żyroskop / klawiatura+dotyk (Web). Rapid development przy małym scope gry — scope nie rośnie bez decyzji użytkownika.

## Gdzie jest co (czytaj punktowo)
| Plik | Kiedy czytać |
| :-- | :-- |
| `STATUS.md` (poniżej, zawsze w kontekście) | stan prac: następny krok, kolejka, ostatnio zrobione, aktywne pułapki |
| `docs/ROADMAP.md` | tylko wpis bieżącego taska: `Grep "^### R-0NN" -A 20` |
| `PROJECT_SPEC.md` | tylko sekcje wskazane w polu **Spec** taska (GDD, protokół BLE §3, kontrakt JSON §4.1, struktura katalogów §5) |
| `docs/FLAME_GUIDELINES.md` | przy taskach w `lib/game`, `lib/ui/overlays`, `lib/app` (R-012, R-016+): idiomy Flame/Forge2D, kolejność `update` — D-019 |
| `docs/DECISIONS.md` | **tylko w razie potrzeby**: task wskazuje `D-xxx`, dotykasz obszaru z tagu w Indeksie, albo coś jest sprzeczne/niejasne |

@STATUS.md

## Cykl pracy nad taskiem
1. `/task-start [R-0NN]` — wybór taska, minimalny kontekst, plan + sketchy-testy (FAZA A `chunk-review-and-tests`).
2. Implementacja zgodnie ze skillem `flutter-architecture-standards` (ładuj go przy każdej pracy z kodem Dart).
3. `/task-done` — weryfikacja, review (FAZA B), zapis stanu do STATUS/ROADMAP/DECISIONS, commit, przypomnienie o `/clear`.
- Przerwanie w połowie taska też kończ `/task-done` (zapisze „W toku / przerwane”), żeby następna sesja wiedziała, gdzie wrócić.
- Nie możesz sam wykonać `/clear` — po zapisaniu stanu zawsze przypomnij o nim użytkownikowi.

## Twarde zasady sesji
- Zanim napiszesz kod większej zmiany, przedstaw plan (tryb planowania) i uzgodnij strukturę klas oraz przypadki brzegowe z użytkownikiem.
- Pracuj małymi, atomowymi krokami (1 moduł / 1 logiczny chunk = ~100–250 linii diffu).
- Nie czytaj całego `PROJECT_SPEC.md`, jeśli zadanie wskazuje konkretne sekcje.
- Nigdy nie odczytuj, nie edytuj ani nie commituj `env.json` (klucze RuntimeDeck). Uruchamianie z `--dart-define-from-file=env.json` jest OK.
- Nie hardkoduj parametrów rozgrywki ani progów Anti-Cheat — wszystko trafia do `GameConfig` / `grill_config.json`.
- Pliki `.dart` edytuj wyłącznie narzędziami `Edit`/`Write` (nie `sed`/PowerShell) — tylko wtedy działa hook granic warstw.
- Komentarze w kodzie i opisy testów — tylko po angielsku i tylko gdy niezbędne (dotyczy `lib/`, `test/`, hooków). Dokumentacja `.md` może zostać po polsku.
- Commit message: krótki, opisowy, jedna linia (np. `implemented input interface contract`). **Nigdy** nie dopisuj `Co-Authored-By: Claude…` ani innych stopek atrybucji.
- Hook zgłasza naruszenie granic warstw → przenieś zależność, nie obchodź reguły. Nowy pakiet w `lib/core`/`lib/config` = zgoda użytkownika + wpis w DECISIONS + biała lista w `.claude/hooks/post_edit_guard.dart`.

## Zakaz manipulacji testami (ZERO WYJĄTKÓW)
- **BEZWZGLĘDNY ZAKAZ modyfikowania asercji, progów lub założeń w testach tylko po to, żeby test przeszedł po zmianie kodu produkcyjnego.**
- Jeśli istniejący test pada, domyślnym założeniem jest **błąd w kodzie produkcyjnym**, nie w teście.
- Modyfikacja testu jest dozwolona **wyłącznie wtedy**, gdy sam test został błędnie zaprojektowany albo zmieniła się jawnie specyfikacja w `PROJECT_SPEC.md` — i wymaga **jawnego uzasadnienia oraz zgody użytkownika przed edycją testu**.

## Zarządzanie kontekstem i kompaktowanie (Compact Instructions)
- Między niezależnymi zadaniami (po `/task-done`) zalecaj `/clear` — stan jest w `STATUS.md`, który wraca automatycznie z CLAUDE.md.
- Jeśli 2–3 próby naprawy tego samego błędu zawiodą, zatrzymaj się, podsumuj wnioski w 5 punktach, zapisz je przez `/task-done` (jako przerwany) i zaproponuj restart z czystym kontekstem.
- **Podczas `/compact` lub auto-compact ZAWSZE zachowuj:**
  1. Bieżący task `R-0NN` i listę zmodyfikowanych plików w bieżącym chunku.
  2. Uzgodnione decyzje architektoniczne, kontrakty interfejsów (`lib/core/`) i zmiany w `GameConfig` (jeszcze niezapisane w DECISIONS).
  3. Dokładną listę nieprzechodzących testów lub błędów `dart analyze` (z nazwą pliku i linią).
  4. Otwarte pytania do użytkownika i uzgodnione przypadki brzegowe testów.
- **Podczas kompaktowania odrzucaj:** pełne logi kompilacji, surowe zrzuty przeszukiwania plików i nieudane ślepe ścieżki (zostaw tylko 1-zdaniowy wniosek, dlaczego dana ścieżka nie zadziałała).

## Komendy
- Analiza statyczna: `dart analyze --fatal-infos` (hook Stop uruchamia ją automatycznie przy zmianach `.dart`)
- Testy: `flutter test` · jeden plik: `flutter test test/core/heat_field_test.dart` · jeden test: `flutter test --plain-name "fragment nazwy"`
- Uruchomienie Web: `flutter run -d chrome --dart-define-from-file=env.json` (bez pliku → config `LOCAL` z `assets/config/grill_config.json`)
- Build Web: `flutter build web --dart-define-from-file=env.json`
