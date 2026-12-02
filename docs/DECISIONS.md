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
| D-004 | 2026-12-01 | [config] [arch] | Priorytet configu: live → cache ostatniego poprawnego live → asset |
| D-005 | 2026-12-01 | [ble] [arch] [ui] | Automatyczny wybór wejścia; BLE tylko dla własnego firmware, jeden build |
| D-006 | 2026-12-01 | [arch] [sim] [ui] | Sealed `GameEvent` z `RunSession` jako jedyny wyzwalacz juice |
| D-007 | 2026-12-01 | [spec-change] [ci] | Scope: Web + Android, audio SFX, firmware w `firmware/` |
| D-008 | 2026-12-01 | [config] [ci] [gotcha] | Klucze env RuntimeDeck, dokładne wersje zależności, `material_ui` zamiast `flutter/material` |
| D-009 | 2026-12-01 | [ui] | Dodatkowe assety efektów: `spark_sheet` (6 klatek) i `burst_star`, animacja z configu |
| D-010 | 2026-12-01 | [config] [anticheat] [gotcha] | Parser `GameConfig`: fail-fast, granice walidacji w kodzie, reguły krzyżowe, int ≤ 2^53 |
| D-011 | 2026-12-01 | [config] [arch] [gotcha] | Warstwowe repo configu: klucz `RUNTIMEDECK_CONFIG_KEY`, spóźniony live do cache, CORS/klucz na Web |
| D-012 | 2026-12-01 | [spec-change] [sim] | `DifficultyCurve`: liniowy lerp zakresów, fala oddechu także po pełnej skali, flare od `flareUpStartRound` włącznie |
| D-013 | 2026-12-01 | [config] [sim] [spec-change] | `HeatField`: 3 nowe pola `heat`, stały interwał flare z kolejkowaniem, miękka krawędź strefy |
| D-014 | 2026-12-01 | [workflow] [ui] | Pętla S5 od razu na docelowych sprite'ach, bez greyboxów; R-022 wchłonięty |
| D-015 | 2026-12-01 | [sim] [gotcha] | Reguły rundy: kolejność push → tick, burnt > timeout, wynik końcowy idempotentny |
| D-016 | 2026-12-01 | [arch] [sim] | Maszyny stanów App/Round: `on(event)`, niedozwolone przejście = no-op, bez powrotu do menu |
| D-017 | 2026-12-01 | [arch] [sim] [config] [spec-change] | `RunSession`: `tick(dt, sausageX, push)` → `List<GameEvent>`, sekcja `round` w configu, nadwyżka `dt` przepada |
| D-018 | 2026-12-01 | [arch] [input] [config] [anticheat] [spec-change] | Kontrakt wejścia, `ImuGestureDetector`, sekcja `input`, cooldown ≥ odstęp kadencji Anti-Cheat |
| D-019 | 2026-12-01 | [arch] [workflow] | Audyt Flame: kod S2–S4 zostaje bez zmian, idiomy Flame obowiązkowe w `lib/game` (`docs/FLAME_GUIDELINES.md`) |
| D-020 | 2026-12-01 | [arch] [input] [config] [anticheat] [spec-change] | Wirtualny kontroler: rampa tiltu `virtualTiltRampPerSec`, Push z cooldownem bez bufora, ramki z `advance(dt)` |
| D-021 | 2026-12-01 | [arch] [input] [ble] [config] [spec-change] | Wybór wejścia tylko w menu (`lock()`), wymuszone fallbacki w jedną stronę, `gyroSampleTimeoutMs`, portret, bez iOS |
| D-022 | 2026-12-01 | [arch] [ble] [input] [anticheat] | Protokół BLE: UUID-y w `BleProtocol`, parser → `ImuSample?`, `BleSeqTracker` z półoknem mod 2^16 |
| D-023 | 2026-12-01 | [arch] [ble] [input] [config] [spec-change] | `BleFrameDecoder` z resync po `bleStaleResyncCount`, seam `BleCentral`, flow łączenia bez auto-retry |
| D-024 | 2026-12-01 | [arch] [config] [input] [ui] [spec-change] [gotcha] | Świat Forge2D w metrach (`grillWidthM`, `maxFrameDtSec`), masa 1 kg, kapsuła wg `ArtMetrics`, `ActiveInputRouter` |
| D-025 | 2026-12-01 | [arch] [input] [ui] | Gra na wąskich interfejsach (`InputSnapshotReader`, `LoopDriven`), wygląd żaru/parówki w `view_mapping.dart` (stałe w `lib/game`) |
| D-026 | 2026-12-02 | [arch] [ui] [spec-change] | Kadr 9:16 przez `GameFrame` (Flutter), ruszt 9:16 = cały widok kamery (`GrateLayout`) |
| D-027 | 2026-12-02 | [arch] [ui] [config] [spec-change] [gotcha] | Żar = shader `coal_bed.frag` na assecie węgli (zastępuje wygląd z D-025); parówka 0.09 i jedna jednostka szerokości |
| D-028 | 2026-12-02 | [arch] [ui] [spec-change] | Pakowanie = przelot do licznika streak w prawym górnym rogu (zamiast bułki), lot jako osobny komponent, tymczasowy retry Push-em |
| D-029 | 2026-12-02 | [arch] [ui] [spec-change] [gotcha] | Kadr = pole gry w metalowej ramie (70%) + stały panel dolny (30%); UI kit w `lib/ui/art` i `lib/ui/widgets`; przyciski dotykowe → `VirtualInputSink` |
| D-030 | 2026-12-02 | [arch] [ui] [input] | Przepływ ekranów przez presentery: `RunHost`/`RunObserver`/`RunReadout`, Push poza grą = PLAY/retry, `BleLinkStatus` w core |
| D-031 | 2026-12-02 | [arch] [ui] [input] [config] [spec-change] | Overlaye jako `Stack` + `ValueListenableBuilder` (nie `overlayBuilderMap`), `round.retryLockSec`, `VirtualTiltMixer` klawiatura + dotyk |
| D-032 | 2026-12-02 | [arch] [ui] | Best Score: werdykt rekordu w pamięci (`BestScoreBook`), zapis w tle tylko przy poprawie, remis ≠ rekord; napisy UI w `UiStrings` |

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

### D-004 · 2026-12-01 · [config] [arch] Priorytet źródeł configu
- **Kontekst:** gra musi działać offline, a live config z RuntimeDeck ma pierwszeństwo.
- **Decyzja:** `LayeredConfigRepository` (czysty Dart, `lib/config`): live (z timeoutem) → ostatni poprawny live z lokalnego cache → `assets/config/grill_config.json`. Do cache trafia wyłącznie config po walidacji; niepoprawny live nigdy nie nadpisuje cache. Brak kluczy RuntimeDeck → od razu asset. Nowy config obowiązuje od następnego runu, nigdy w trakcie. `ConfigSource {live, cachedLive, bundled}` pokazywany w menu.
- **Konsekwencje:** start gry nie czeka dłużej niż timeout; asset musi zawsze przechodzić walidację (test).

### D-005 · 2026-12-01 · [ble] [arch] [ui] Wybór wejścia i zakres BLE
- **Kontekst:** BLE nie ma standardowego profilu kontrolera IMU; Web Bluetooth wymaga znanego Service UUID; protokół Triki jest zamknięty.
- **Decyzja:** domyślnie telefon z żyroskopem → `PhoneGyroInput`, w przeciwnym razie → wirtualny kontroler (klawiatura + dotyk). Połączony BLE nadpisuje wybór; rozłączenie wraca do domyślnego. BLE łączy się tylko z własnym firmware M5Stack (UUID z `ble_protocol.dart`). Jeden build dla wszystkich; przycisk BLE ukryty, gdy platforma go nie obsługuje. Wybór robi czysty `InputSourceSelector` z wstrzykiwanymi `InputCapabilities`.
- **Konsekwencje:** recenzenci bez sprzętu widzą funkcję, a demo działania pokazuje README (wideo).

### D-006 · 2026-12-01 · [arch] [sim] [ui] Zdarzenia domenowe jako źródło juice
- **Decyzja:** `RunSession` (czysty Dart) emituje sealed `GameEvent`. VFX, screen shake, hitstop, haptyka, LED, audio i animacje HUD reagują wyłącznie na zdarzenia/stan — nie liczą reguł gry.
- **Konsekwencje:** logika testowalna bez Flame; dodawanie efektów nie dotyka `lib/core`.

### D-007 · 2026-12-01 · [spec-change] [ci] Zakres projektu
- **Decyzja:** platformy: Web (główny deploy, GitHub Pages) + Android (APK jako artefakt CI); iOS poza zakresem. Dodane do zakresu ponad spec: audio SFX (R-025, `flame_audio`, sekcja `audio` w configu) oraz firmware M5Stack w `firmware/` (R-028, PlatformIO). Lista assetów graficznych: `docs/assets.txt`, prompty: `docs/ASSET_PROMPTS.md` (R-003).
- **Konsekwencje:** nowe zależności (`flame_audio`) tylko w `game`/`infrastructure`; hooki Dart nie obejmują `firmware/`.

### D-008 · 2026-12-01 · [config] [ci] [gotcha] Env, wersje zależności, Material
- **Kontekst:** scaffold R-002 na Flutter 3.50.1 / Dart 3.14; spec nie nazywał kluczy RuntimeDeck.
- **Decyzja:** klucze `RUNTIMEDECK_BASE_URL` i `RUNTIMEDECK_API_KEY` (`lib/app/app_env.dart`, czytane tylko tam, `AppEnv` wstrzykiwane przez konstruktor); `hasRuntimeDeck` wymaga obu niepustych po `trim()`. Zależności przypięte dokładnie (bez `^`), CI na tej samej wersji Fluttera. `--org com.codebusters`, bez iOS (`cupertino_icons` usunięte).
- **Gotcha:** od Fluttera 3.50 Material to osobny pakiet `material_ui` (`package:material_ui/material_ui.dart`), nie `package:flutter/material.dart`. Test `AppEnv.fromEnvironment()` zakłada `flutter test` bez `env.json`.
- **Konsekwencje:** podbicie wersji = świadoma zmiana `pubspec.yaml` + `flutter-version` w `ci.yml`; wartości z env trimować w miejscu użycia.

### D-009 · 2026-12-01 · [ui] Assety efektów: iskra jako sprite sheet, rozbłysk jako pojedynczy sprite
- **Kontekst:** R-003 — lista assetów nie miała iskier (Flare-Up, §2.2) ani rozbłysku przy udanym `Push`; użytkownik zgodził się je dodać.
- **Decyzja:** `spark_sheet.png` 384×64 = 6 klatek 64×64 w rzędzie (`SpriteAnimationData.sequenced`, emitowane przez `ParticleSystemComponent`); `burst_star.png` 128×128, jedna klatka, animacja (skala/obrót/fade/tint) w kodzie. Oba białe, tintowane w kodzie.
- **Konsekwencje:** liczba klatek = 6 zapisana w `docs/assets.txt` (zmiana = aktualizacja listy); `stepTime`, liczba iskier i parametry rozbłysku w `GameConfig.juice` (R-023), nie w kodzie.

### D-010 · 2026-12-01 · [config] [anticheat] [gotcha] Kontrakt parsera `GameConfig`
- **Kontekst:** R-004 — walidacja configu z assetu / RuntimeDeck / cache; review wskazał wartości po cichu wyłączające Anti-Cheat.
- **Decyzja:** `GameConfig.parse(String)` / `fromJson(Object?)` → sealed `ConfigParsed | ConfigInvalid(ConfigError)`; pierwszy błąd wygrywa (kolejność: `schemaVersion`, heat, physics, difficulty, antiCheat, reguły między sekcjami); nieznane klucze ignorowane. Granice dziedzin (np. `cellCount ≥ 2`) to niezmienniki schematu w kodzie, nie balans. Reguły krzyżowe na obu końcach `d`: `targetMin < targetMax`, `telegraph < interval`, `minRoundDurationMs < roundTimeLimit`. `cookIntegrityTolerance ∈ (0,1)`; `minHardwareGyroVariance = 0` = celowo wyłączona kontrola żyroskopu.
- **Gotcha:** pola int przyjmują każdą całkowitą liczbę `|v| ≤ 2^53−1` (Web dekoduje `3.0` jako int); `fromJson` wymaga `Map<String, Object?>` (jak z `jsonDecode`) — cache w R-005 podawać przez `parse`.
- **Konsekwencje:** fala oddechu może wypchnąć okno poza `[0,1]` — przycina `DifficultyCurve` (R-006). Nowe sekcje (`input`/`juice`/`audio`) = nowy plik `part` + wpis w kolejności fail-fast.

### D-011 · 2026-12-01 · [config] [arch] [gotcha] Warstwowe repozytorium configu
- **Kontekst:** R-005 — implementacja D-004; API RuntimeDeck wymaga nazwy configu w ścieżce.
- **Decyzja:** trzeci klucz env `RUNTIMEDECK_CONFIG_KEY`; `AppEnv.hasRuntimeDeck` wymaga wszystkich trzech. `LayeredConfigRepository` łapie każdy błąd (także `Error`) live i cache → fallback; niepoprawny asset → `StateError` (błąd builda). Live po timeoucie jest walidowany i zapisywany do cache (obowiązuje od następnego runu); uszkodzony cache jest pomijany, nie czyszczony; zapis cache nie blokuje startu. Czytnik assetu: `AssetConfigReader` (`asset_config_reader.dart`).
- **Gotcha:** `X-API-Key` wymusza preflight CORS na Web — bez `Access-Control-Allow-Headers: x-api-key` live cicho spada do fallbacku (testy tego nie wykryją). Klucz z `--dart-define` jest jawny w buildzie Web — traktować jako publiczny (tylko odczyt configu).
- **Konsekwencje:** bootstrap (R-016) jest właścicielem `http.Client` i woła `close()`; `env.json` / `env.example.json` mają trzy klucze.

### D-012 · 2026-12-01 · [spec-change] [sim] Krzywa trudności
- **Kontekst:** R-006 — tabela §2.5 dla `d=0.5` nie zgadzała się z liniowym lerpem zakresów §4.1.
- **Decyzja:** parametry rundy = `Range.lerp(d)` zakresów z configu (tabela §2.5 orientacyjna, bez keyframe'ów). `base = (n−1)/(maxRoundForFullScale−1)` z clampem; `d = clamp(base + A·sin(2π·((n−1) mod period)/period), 0, 1)` — fala działa także od pełnej skali, więc #30+ oscyluje w `[1−A, 1]`. Flare-Upy dla `n ≥ flareUpStartRound`. `RoundParams` + sealed `FlareSchedule` (`FlaresDisabled | FlaresEnabled`) w `round_params.dart`.
- **Konsekwencje:** po pełnej skali `RoundParams` powtarzają się bitowo co okres (faza modulo). Niezmienniki `targetMin < targetMax` i `telegraph < interval` wynikają z reguł krzyżowych parsera (D-010) — lerp ich nie łamie.

### D-013 · 2026-12-01 · [config] [sim] [spec-change] Pole ciepła i cykl Flare-Upów
- **Kontekst:** R-007 — §2.2 nie określał poziomu żaru, siły szumu ani szerokości strefy flare; zasada „zero hardkodu”.
- **Decyzja:** nowe pola `heat.baseHeat` (>0), `heat.noiseAmplitude` (≥0, może > base → strefy 0.0), `heat.flareUpZoneHalfWidthNorm` (0,1] — dopisane do kontraktu §4.1, `schemaVersion` bez zmian. Kształt szumu (3 fale: liczba falowa/prędkość/waga) to stałe algorytmu w `heat_field.dart`. Flare: pierwszy Telegraph po `intervalSec`, potem stały interwał, losowa tylko strefa; gdy `telegraph + active > interval`, kolejny czeka (brak nakładania). Active: mnożnik `1 → flareUpHeatMultiplier` ze smoothstep od środka strefy; Telegraph nie zmienia ciepła. `FlareCycle` + sealed `FlarePhase` w `flare_cycle.dart`.
- **Konsekwencje:** live config w RuntimeDeck i stary cache bez nowych pól są odrzucane (fallback do assetu) — trzeba dopisać pola w RuntimeDeck. Duże `dt` przeskakuje pełne cykle, zużywając po 1 losowaniu strefy, więc stan = wiele małych kroków; koszt O(dt/cykl) — pętla gry clampuje `dt`.

### D-014 · 2026-12-01 · [workflow] [ui] Pętla S5 od razu na docelowych sprite'ach
- **Kontekst:** assety z `assets/images/` (R-003) są gotowe i przetworzone przed startem S5; greyboxy byłyby wyrzucone w R-022.
- **Decyzja:** R-016–R-018 rysują docelowe sprite'y (tło, ruszt, parówka z cross-fade raw → cooked → burnt, żar z `flame_glow` + `BlendMode.plus`, bułka); R-022 porzucony, jego DoD rozdzielone na R-016–R-018. Sprite'y efektów (`smoke_puff`, `spark_sheet`, `burst_star`) zostają w R-023.
- **Zasady:** rozmiar sprite'a wynika z wymiarów bryły w `GameConfig` (nie odwrotnie) — regeneracja grafik nie zmienia fizyki; przełączalny tryb debug (hitboxy, ciepło, doneness); komponenty Flame tylko rysują stan z `core` (bez testów jednostkowych, więc bez logiki).
- **Konsekwencje:** S5 nieco większy zakres na task; przy R-016 sprawdzić proporcje bryły parówki względem grafiki 256×512 (pionowa — leży w poprzek ruchu w osi X).

### D-015 · 2026-12-01 · [sim] [gotcha] Reguły rundy i wysmażanie
- **Kontekst:** R-008 — §2.3/§2.4 nie określały remisów w jednej klatce ani granicy timera.
- **Decyzja:** okno `[targetMin, targetMax]` domknięte (wspólne `SausageCookModel.gradeOf`); `doneness` bez górnego limitu. `RoundRules.tick`: spalenie przed timeoutem, timeout przy `elapsed >= timeLimit`. `RunSession` woła w klatce najpierw `push`, potem `tick` — remis z timeoutem wygrywa gracz. Wynik `Packed`/`Failed` jest końcowy (kolejne wywołania go zwracają). Ujemne `dt`/`heat` → tylko `assert` (pętla gry ich nie podaje).
- **Konsekwencje:** R-010 musi trzymać kolejkę push → tick (test) i zdecydować: nowe `RoundRules` na rundę vs `reset()` (model ma `reset()`). Gotcha: NaN `doneness` przechodzi `gradeOf` jako `ideal` (obie nierówności fałszywe) — w release łapie to tylko źródło ciepła/`dt`; rozważyć guard przy R-010.

### D-016 · 2026-12-01 · [arch] [sim] Maszyny stanów App/Round
- **Kontekst:** R-009 — §2.6 nie określał polityki niedozwolonych przejść; `Push` i timery przychodzą asynchronicznie.
- **Decyzja:** sealed stan + sealed zdarzenie; `S on(E)` w bazie = zagnieżdżone exhaustive `switch` (stan, potem zdarzenie) z jawną listą zdarzeń, bez `default`/`_`. Niedozwolone przejście → no-op, zwraca `this` (ta sama instancja; wywołujący może sprawdzić `identical`). `RunSummary` → tylko `RetryRequested` → `Playing` (brak powrotu do `StartMenu`). `Failed` końcowy. Nazwy zdarzeń: `SpawnCompleted`, `PackAccepted`, `RoundLost`, `PackAnimationCompleted`, `PlayRequested`, `RunEnded`, `RetryRequested`.
- **Konsekwencje:** czas spawnu/animacji pakowania i streak liczy `RunSession` (R-010). Uwaga na bliskie nazwy: stan `Failed`/zdarzenie `RoundLost` vs `RoundFailed` (`RoundOutcome`) i planowane `GameEvent` `Packed`/`RunFailed` — rozróżniać po pliku/typie.

### D-017 · 2026-12-01 · [arch] [sim] [config] [spec-change] RunSession i zdarzenia domenowe
- **Kontekst:** R-010 — brak w configu czasów spawnu/animacji pakowania; `InputSnapshot` powstaje dopiero w R-011; nazwy `FlareTelegraph`/`FlareActive` z DoD kolidują z klasami `FlarePhase`.
- **Decyzja:** nowa wymagana sekcja `round` (`spawnDurationSec`, `packAnimationSec`, oba > 0), dopisana do §4.1 (`schemaVersion` bez zmian). `RunSession.tick(dt, {sausageX, push})` → `List<GameEvent>`; R-011 adaptuje `InputSnapshot` do tego wywołania. Zdarzenia flare: `FlareTelegraphStarted`/`FlareActiveStarted(zoneCenter)`. Wszystkie zdarzenia (też `SausageSpawned` po konstrukcji/`restart()`) płyną tylko przez `tick` (kolejka pending). Jeden `tick` zmienia stan rundy max raz — nadwyżka `dt` za granicą spawnu/pakowania przepada. Nowe `RoundRules` na rundę; `restart()` = nowy run (stan ustawiany wprost, `Failed` z D-016 zostaje końcowy dla rundy). `sausageX` nieskończone/NaN → `ArgumentError` (zamyka gotcha NaN z D-015). `AppState` poza sesją — gra mapuje `RunFailed` → `RunEnded(streak: session.streak)`.
- **Konsekwencje:** live config z RuntimeDeck musi zawierać pełny JSON z §4.1 (sekcja `round` + pola `heat` z D-013), inaczej fallback do assetu. Wykrywanie startu flare porównuje stan przed/po `tick` — fazy przeskoczone dużym `dt` nie emitują zdarzeń (pętla gry clampuje `dt`).

### D-018 · 2026-12-01 · [arch] [input] [config] [anticheat] [spec-change] Kontrakt wejścia i detekcja gestów
- **Kontekst:** R-011 — §3 nie określał, kto liczy `tiltX`/`isPushTriggered`, jak zbierać ramki ~50 Hz do ticków ~60 fps ani parametrów detekcji.
- **Decyzja:** źródła IMU podają `ImuSample` (g, rad/s, czas urządzenia) do `ImuGestureDetector` (nazwa bez kolizji z widgetem `GestureDetector`) → `ControllerFrame`; próbka NaN/Inf → `null`, stan bez zmian. Tilt: `ax / tiltFullScaleG`, clamp, martwa strefa z przeskalowaniem, EMA `α = 1 − exp(−dt/τ)`, pierwsza próbka inicjalizuje filtr. Push: `|‖a‖ − 1 g| > pushThresholdG` (ściśle), uzbrojenie dopiero po próbce pod progiem, cooldown jako licznik malejący o `dt`; cofnięty czas (reboot, zawinięcie uint32) = `dt` 0. `InputLatch` trzyma Push do `take()` → `InputSnapshot`. Nowa wymagana sekcja `input` (dopisana do §4.1) + reguła `pushCooldownMs ≥ 1000 / antiCheat.maxPushCadenceHz`.
- **Konsekwencje:** `ImuSample` w osobnym pliku (parsery R-013/R-014 nie zależą od detektora). Źródło woła `reset()` przy każdym nowym połączeniu (R-015) — inaczej uzbrojenie z poprzedniej sesji pozwala na fantomowy Push. Przy progu ≥ 1 g spadek swobodny nigdy nie wyzwala Push (reaguje tylko pchnięcie). R-014: `timestampMs` czytać `getUint32`. Live config bez sekcji `input` → fallback do assetu.

### D-019 · 2026-12-01 · [arch] [workflow] Audyt Flame i guideline warstwy gry
- **Kontekst:** obawa, że projekt implementuje własne pętle zamiast Flame. Audyt R-000…R-011: Flame + Forge2D są w spec (§1, §2.1, §5) i w `pubspec.yaml` od R-002; w `lib/` brak jakiejkolwiek pętli gry (`Ticker`/`Timer`/`Future.delayed`), `main.dart` to placeholder. Cały kod to czysty Dart w `core`/`config` z krokiem `tick(dt)`.
- **Decyzja:** nic nie jest przepisywane ani usuwane. `RunSession`/`HeatField`/`FlareCycle`/FSM/input zostają modelem wołanym z `HotdogForgeGame.update(dt)` (jedno miejsce tykania, clamp `dt` przez nowe pole `maxFrameDt` w R-016). W `lib/game`, `lib/ui/overlays` obowiązują idiomy Flame z `docs/FLAME_GUIDELINES.md` (efekty, `ParticleSystemComponent`, `CameraComponent`, `overlayBuilderMap`, `HasGameReference`, `KeyboardEvents` → `VirtualInputSink`, `HasTimeScale`, `AudioPool`). Reguły gry nie trafiają do `TimerComponent`/efektów.
- **Konsekwencje:** wpisy R-012, R-016–R-018, R-020, R-023, R-025 doprecyzowane o API Flame (zakres bez zmian). R-023: „pule cząsteczek” → limit cząsteczek/emiterów z configu. `flame_test` tylko po zgodzie użytkownika.

### D-020 · 2026-12-01 · [arch] [input] [config] [anticheat] [spec-change] Wirtualny kontroler (klawiatura + dotyk)
- **Kontekst:** R-012 — §3 pkt 3 nie określał, jak wygładzać skokowe wejście z klawiszy, jak ograniczać spam Spacji ani skąd brać zegar ramek bez własnych timerów (D-019).
- **Decyzja:** `VirtualInputSink` (`setTiltTarget` z clampem, NaN/Inf → 0, `releaseTilt`, `pressPush`) + osobny `FrameDrivenInput.advance(dtSec)` (ISP: overlaye nie tykają czasu). `KeyboardTouchInput`: tilt dąży do celu liniowo z nowym wymaganym polem `input.virtualTiltRampPerSec` (> 0, asset 6.0, dopisane do §4.1), bez przestrzelenia; Push trzymany do najbliższej ramki, cooldown `pushCooldownMs` liczony od ramki, w której Push wyszedł (nie od naciśnięcia — inaczej skok `dt` skracał odstęp poniżej progu), naciśnięcie w cooldownie przepada (bez bufora) — ta sama reguła kadencji Anti-Cheat co D-018. `advance` z `dt ≤ 0`/NaN/Inf → brak ramki; `timestampMs` = zsumowany czas gry, `seqNum` zawija się jak uint16, pola IMU = 0.
- **Konsekwencje:** gra (R-016) mapuje klawisze na −1/0/+1 w `KeyboardEvents` i woła `advance(dt)` w `update` przed `InputLatch.take()`. Live config bez `virtualTiltRampPerSec` → fallback do assetu.

### D-021 · 2026-12-01 · [arch] [input] [ble] [config] [spec-change] Wybór wejścia w menu i żyroskop telefonu
- **Kontekst:** R-013 — kontroler M5Stack ma tylko autor, ale ma działać na Web i APK; menu główne widać raz po starcie (nie da się wrócić).
- **Decyzja:** jeden build bez build option (D-005); przycisk BLE w menu, gdy platforma wspiera BLE, uprawnienia Androida dopiero po tapnięciu (R-015). `InputSourceSelector`: start mobile+gyro → `phoneGyro`, inaczej `virtual`; BLE nadpisuje. `lock()` przy wyjściu z menu → BLE niedostępne, po nim tylko wymuszone fallbacki w jedną stronę (rozłączenie BLE → domyślne; cisza czujnika > `input.gyroSampleTimeoutMs` (nowe wymagane pole, > 0, asset 1000, ściśle większe) → `virtual` do końca sesji). Czas z `advance(dt)`. `PhoneGyroInput`: `sensors_plus` 50 Hz, m/s² ÷ 9.80665, `ax = −x` (prawa krawędź w dół → tilt +), `gx` = gyro `y` (oś tiltu w portrecie), nieskończony odczyt gyro pomijany. Wymuszony portret „normalny” (`screenOrientation="portrait"`). Z DoD usunięte uprawnienie DeviceMotion na iOS (D-007).
- **Konsekwencje:** R-016 woła `selector.onPhoneSensorFrame()` dla każdej ramki `PhoneGyroInput`, `advance(dt)` w `update`, `lock()` przy starcie gry; `probeInputCapabilities(bleTimeout:)` ze stałą bootstrapu. Znak tiltu do weryfikacji na urządzeniu w R-016. Live config bez `gyroSampleTimeoutMs` → fallback do assetu.

### D-022 · 2026-12-01 · [arch] [ble] [input] [anticheat] Protokół BLE i śledzenie `seqNum`
- **Kontekst:** R-014 — §3 nie podawał UUID-ów ani semantyki zgubionych/powtórzonych ramek.
- **Decyzja:** `BleProtocol` (stałe w kodzie, nie w `GameConfig` — kontrakt z firmware, live config nie może go zepsuć): serwis `4b74e95b-123f-48e5-966d-56184d5df9c7`, Notify IMU `0f473ccd-f19b-42ca-9e10-aaa9b707db9c`, Write LED `3804e106-459e-4e90-8df5-660d9a3af90c`; kody LED jawnym `switch` (nie `enum.index`). `BleImuPacketParser.parse` → `ImuSample?` (`null` gdy długość ≠ 14, działa na widokach `Uint8List`). `BleSeqTracker.observe` → sealed `SeqFirst`/`SeqInOrder(lost)`/`SeqDuplicate`/`SeqStale`: odległość mod 2^16, `1..32767` do przodu, `≥ 32768` stale; duplikat/stale nie przesuwa odniesienia.
- **Konsekwencje:** firmware R-028 kopiuje UUID-y i format. R-015: `reset()` trackera (i detektora) przy każdym połączeniu; ramki `SeqDuplicate`/`SeqStale` nigdy nie trafiają do `ImuGestureDetector`; reboot firmware bez rozłączenia może zablokować odniesienie (seria stale) lub dać ogromne `lost` → polityka resync (N kolejnych stale ⇒ `reset()`) do ustalenia w R-015.

### D-023 · 2026-12-01 · [arch] [ble] [input] [config] [spec-change] Dekoder ramek BLE i flow łączenia
- **Kontekst:** R-015 — D-022 zostawił politykę resync po reboocie firmware; `UniversalBle` jest statyczne (nietestowalne).
- **Decyzja:** czysty `BleFrameDecoder` (core): parser → tracker → detektor; dup/stale nie trafiają do detektora; `input.bleStaleResyncCount` (nowe wymagane pole, > 0, asset 25) kolejnych stale ⇒ `reset()` trackera **i** detektora, N-ta ramka przyjęta jako pierwsza (Push uzbraja się od nowa); duplikat neutralny dla serii. `BleCentral` = wąski seam nad `UniversalBle`. `BleTrikiSimulatorInput.connect()`: uprawnienia → skan z `withServices` → **pierwsze** trafienie → connect (łącze obserwowane już przed connect; zerwanie/`dispose` w trakcie ⇒ `BleFailed` i rozłączenie) → Notify; sealed `BleLinkStatus`; zerwanie ⇒ `BleDisconnected`, **bez auto-reconnect**. LED: Write Without Response, powtórzony stan pomijany, błąd zapisu połykany. Manifest: `BLUETOOTH_SCAN` (`neverForLocation`), `BLUETOOTH_CONNECT`, `ACCESS_FINE_LOCATION` ≤ API 30.
- **Konsekwencje:** R-016 spina `statusChanges` z `InputSourceSelector` i podaje timeouty jako stałe bootstrapu (na Web `scanTimeout` obejmuje okno wyboru). Live config bez `bleStaleResyncCount` → fallback do assetu. Próg do strojenia na sprzęcie (R-028).

### D-024 · 2026-12-01 · [arch] [config] [input] [ui] [spec-change] [gotcha] Świat gry, dopasowanie sprite'ów i routing wejścia
- **Kontekst:** R-016 — config miał tylko znormalizowaną szerokość parówki (Forge2D potrzebuje metrów), D-019 wymagał clampu `dt`; PNG-i mają przezroczyste marginesy (hitbox ≠ widoczna parówka), a 0.08 przy realnych proporcjach 1:5.3 dawało parówkę wyższą niż ruszt.
- **Decyzja:** nowe wymagane pola `physics.grillWidthM` (> 0, asset 10.0) i `physics.maxFrameDtSec` (`(0, 0.25]`, asset 0.05); `sausageHalfWidthNorm` 0.08 → 0.03 (§4.1 zaktualizowany). Masa parówki = 1 kg (gęstość = 1/pole) ⇒ `tiltForce` = przyspieszenie przy pełnym tilcie. Ruch tylko w X: grawitacja 0 + `fixedRotation` + zerowanie `vy` (bez `PrismaticJoint` — R-018 przełącza ciało w kinematic). Bryła = pionowa kapsuła o proporcjach widocznej parówki; sprite i ruszt skalowane przez zmierzone granice nieprzezroczystości (`ArtMetrics` w `lib/game/game_assets.dart`, stałe warstwy gry, nie config); bandy = wewnętrzna krawędź ramy, kamera `visibleGameSize` = cała krata, węgle „cover”. `ActiveInputRouter` (core): wszystkie źródła subskrybowane, do `InputLatch` trafia ramka aktywnego (sprawdzane per ramka), ramka telefonu zawsze resetuje watchdog; gra czyta wejście przez `router.take()`, który czyści latch przy zmianie aktywnego źródła (stary Push BLE nie wystrzeli po fallbacku); błąd strumienia źródła połykany (źródło milknie, decydują fallbacki selektora). Klawiatura: `KeyboardControls` konsumuje tylko klawisze gry (skróty przeglądarki działają), tilt zwalniany przy utracie fokusu i zmianie stanu aplikacji, odtwarzany z wciśniętych klawiszy po powrocie fokusu; Ctrl/Cmd + klawisz gry → przeglądarka. Clamp `dt` = czysta `clampFrameDt` (core): ujemne/NaN/Inf → 0. Mapowanie `BleLinkStatus` → selektor w `AppBootstrap` (`BleFailed` = rozłączenie). Bez menu `lock()` od razu przy starcie.
- **Konsekwencje:** regeneracja grafik ⇒ ponowny pomiar `ArtMetrics`. Live config musi mieć nowe pola `physics`. Timeouty BLE/live są stałymi bootstrapu (do rozważenia w configu przy R-019). Dopasowanie hitboxów zweryfikowane ręcznie w Chrome (F3); live config i CORS nadal nieprzetestowane.

### D-025 · 2026-12-01 · [arch] [input] [ui] Pętla RunSession w grze i mapowanie wyglądu
- **Kontekst:** R-017 — gra miała tykać `RunSession` i pokazywać żar/doneness; konstruktor gry brał konkretne `ActiveInputRouter`/`InputSourceSelector`, a komponenty Flame nie mają testów (D-014).
- **Decyzja:** w `core` wąskie interfejsy `InputSnapshotReader` (`take()`) i `LoopDriven` (`advance(dt)`, implementują go `FrameDrivenInput` i selektor); gra dostaje `RunSession` z `AppBootstrap` (`Random()` bez ziarna tylko w composition root) i listę zegarów wejścia w kolejności (klawiatura przed selektorem). Mapowanie stan → wygląd w czystym Darcie `lib/game/view_mapping.dart` (testowane): glow 0 → `restOpacity` przy `baseHeat` → 1 przy `baseHeat × flareUpHeatMultiplier`; telegraph = puls ×3 ze smoothstep strefy; cooked 100% przy `targetMin`, burnt narasta od środka okna do 40% przy `targetMax`, 100% po nim. Stałe wyglądu w `lib/game` (nie `GameConfig`) — do ewentualnego przeniesienia do `juice` w R-023. `RunSession.sausageHeat` (0 poza smażeniem) dla debug-tekstu F3.
- **Konsekwencje:** wygląd żaru/flary oceniony przez użytkownika jako zły — do przeróbki wg mockupu referencyjnego; `CoalBedComponent` alokuje `ColorFilter` co klatkę w strefie flary (do cache przy przeróbce). Tłumienie parówki ustawiane na `SausageSpawned`.

### D-026 · 2026-12-02 · [arch] [ui] [spec-change] Kadr gry 9:16 i ruszt jako cały widok
- **Kontekst:** R-030 — użytkownik: gra zawsze 9:16 (także Web), reszta okna = puste tło; nowy asset `grill_grate.png` 1152×2048 (9:16) z miejscem na HUD pod ramą.
- **Decyzja:** letterbox w Flutterze, nie w kamerze Flame: `GameFrame` (`lib/app`) = `ColoredBox(#101010)` → `Center` → `AspectRatio(9/16)` → `GameWidget`, więc overlaye HUD/kontrolki (R-020) też siedzą w kadrze. Ruszt wypełnia cały widok: `GrateLayout` (`lib/game/game_assets.dart`) — otwór (1004/1152) = `grillWidthM`, środek ramy (y 97–1688 z 2048) w `y = 0`; kamera `visibleGameSize` = sprite, `position` = środek sprite'a. Proporcja i kolor kadru to stałe układu (nie `GameConfig`); test pilnuje `GameFrame.aspectRatio == ArtMetrics.grateAspect` i wymiarów PNG. §2.1 specu uzupełniony o kadr.
- **Konsekwencje:** podmiana assetu rusztu ⇒ ponowny pomiar `ArtMetrics` (test PNG to wyłapie dla proporcji/szerokości otworu). Na wysokich telefonach cienkie pasy góra/dół. Dotyk w pasach letterboxu nie trafia do gry. `flame_glow` rozciągnięty na wysoką ramę wygląda jeszcze gorzej — do usunięcia w R-029; parówka wizualnie mała względem nowego rusztu (strojenie wyglądu później).

### D-027 · 2026-12-02 · [arch] [ui] [config] [spec-change] [gotcha] Shader żaru i rozmiar parówki
- **Kontekst:** R-029 — 16 rozciągniętych `flame_glow` wyglądało źle (D-025); użytkownik: żar za słaby/statyczny, parówka za mała na ruszcie 9:16.
- **Decyzja:** `shaders/coal_bed.frag` na `coals_burning.jpg` (JPEG q90 z `art_src/raw/coals-burning.png`): wersja zimna + maski czerwień/żółć z koloru, intensywność wygładzona kernelem po 16 komórkach (`vec4`×4, `resampleCells` dla innego `cellCount`), oddychanie szumem (multiplikatywnie — zimne = czarne), poświata 12 próbek maski. Telegraph = narastanie z pogłębiającym się pulsem do progu płomieni (bez płomieni), active = pełny żar (§2.2 zmieniony). Logika i układ uniformów w czystym Darcie (`view_mapping.dart`, `coal_bed_uniforms.dart`, test synchronizacji z `.frag`), stałe wyglądu w `CoalShaderTuning` (lib/game). Usunięte `grill_bg_coals`/`flame_glow`, `zoneWeight`/`telegraphPulse` (za zgodą). `sausageHalfWidthNorm` 0.03 → 0.09 (§4.1).
- **Gotcha:** próbkowanie ciepła brało `sausageHalfWidthNorm` jako jednostki `x ∈ [-1, 1]`, fizyka jako ułamek pełnej szerokości ⇒ teraz `PhysicsConfig.sausageHalfWidthX` (= 2×norm) i `sausageHalfWidthM`. `FlutterFragCoord` w Flame = współrzędne lokalne rysowanego prostokąta (zweryfikowane przy letterboxie). `NaN.clamp` w Darcie = górna granica.
- **Konsekwencje:** ~14 próbek tekstury/piksel — sprawdzić wydajność na Androidzie; błąd ładowania shadera = brak żaru (log), nie crash gry. Szerszy uśredniany pas ciepła — do ogrania balansu.

### D-028 · 2026-12-02 · [arch] [ui] [spec-change] Przelot do licznika streak zamiast bułki
- **Kontekst:** R-018 — bułka `hotdog_bun_open` nad parówką nie mieści się w ramie 9:16 (~3 m nad parówką), wyszła za mała i wyglądała źle (ocena użytkownika).
- **Decyzja:** w prawym górnym rogu kadru `StreakCounterComponent` (Flame, w świecie — kamera stała): ikonka = bułka + `sausage_cooked`, liczba po lewej (tekst 64 px skalowany do metrów). `Packed` → osobny `SausageFlightComponent` (kopia warstw z bieżącym wysmażeniem) leci `MoveEffect`/`ScaleEffect` przez `packAnimationSec` i maleje do parówki z ikonki; po dolocie `pop(streak)` (scale-pop liczby i ikonki) — punkt pod SFX w R-025. Lot niezależny od ciała, bo `SausageSpawned` przychodzi w tej samej klatce, w której kończy się `Packing`. Ciało: `pack()` (wyłączone + ukryte), `respawn(x = 0)` z lądowaniem przez `spawnDurationSec`. Układ w czystym Darcie `StreakCounterLayout` (testy), stałe wyglądu w `lib/game`. Do R-019: Push w `Failed` → `restartRun()` (= `session.restart()`, bez przebudowy gry); tilt tylko w `Spawning`/`Grilling`. §2.4 specu zmieniony.
- **Konsekwencje:** HUD (R-020) nie dubluje streaka; pod licznik dołożyć tło/ramkę, ograniczyć szerokość liczby, przenieść przycisk dźwięku z mockupu. Asset bułki używany tylko w ikonce. `ArtMetrics.*Opaque*` nie są sprawdzane testem względem alfy PNG — po regeneracji grafik zmierzyć ręcznie.

### D-029 · 2026-12-02 · [arch] [ui] [spec-change] [gotcha] Pole gry w ramie + panel dolny, UI kit
- **Kontekst:** R-031 — assety UI z `art_src/raw/ui-elements` i mockup: ruszt w metalowej ramie, pod nim panel z paskiem wysmażenia i przyciskami (zastępuje „ruszt = cały widok” z D-026).
- **Decyzja:** `GameScreen` (lib/app) dzieli kadr 9:16: górne 70% = `GameWidget` o proporcji `FieldLayout.aspect`, dolne 30% = `BottomPanel` (zawsze, niezależnie od wejścia). Kamera = `FieldLayout`: rama `field_frame` (9-slice w świecie, `NineSliceComponent` + wspólne `paintNineSlice` — `NineTileBox` ma int-owy `destTileSize`) z otworem = ściany, środek otworu w `y = 0`; ruszt/węgle przycięte w pionie i przycięte (`clipRRect`) do otworu + 20 px zakładu, tło gry przezroczyste (rogi ramy = tło kadru). Panel = cała płyta 15:8 bez 9-slice (cięta z `alternate-lower-panel.png`; proporcje slotu stałe, test pilnuje). Stałe grafik (`UiArt`, `NineSlice`) w `lib/ui/art` (czysty `dart:ui`), importowane też przez `lib/game` — świadomy wyjątek. Widgety: `PressableImageButton` (pointer-down, zapadnięcie 5% + 12% przyciemnienia, multi-touch = jeden hold, zwolnienie w `dispose`), `AudioToggleButton` (off = 0.82 + przyciemnienie, stan lokalny do R-025), `TimerBadge`, `CookProgressBar` (+ `CookBarGeometry`), `TouchControls` → `VirtualInputSink` (ten sam sink co klawiatura). HUD na stałych `HudPreview` do R-020. Licznik streak: tło `bar`, ten sam margines co timer, miejsce na 3 cyfry.
- **Gotcha:** `dart format` na całym `lib`/`test` przeformatowuje niezmienione pliki (inny styl w repo) — formatuj tylko pliki taska. `Matrix4.getMaxScaleOnAxis` uwzględnia oś Z (=1 przy `Transform.scale`). Bez przodka `Material` tekst dostaje żółte podkreślenia — `GameScreen` daje `DefaultTextStyle`.
- **Konsekwencje:** nowe assety rusztu/ramy ⇒ ponowny pomiar `UiArt`/`ArtMetrics` (testy wymiarów PNG). Puszczenie przycisku dotykowego zeruje tilt także przy trzymanym klawiszu (do arbitrażu w R-020). Zmiana `panelFraction` ⇒ nowa płyta panelu.

### D-030 · 2026-12-02 · [arch] [ui] [input] Przepływ ekranów przez presentery
- **Kontekst:** R-019 — gra startowała od razu (`lock()` w bootstrapie) i retry robił tymczasowy Push w `Failed`; presentery nie mogą importować `infrastructure` (hook), a `BleLinkStatus` tam leżał.
- **Decyzja:** w `lib/core/simulation/run_observer.dart`: `RunReadout` (odczyt sesji, implementuje `RunSession`), `RunObserver.onRunTick(run, events)`, `RunHost` (`isRunning`, `onIdlePush`). `HotdogForgeGame` tyka sesję tylko gdy `host.isRunning`; inaczej Push → `onIdlePush` (menu = PLAY, podsumowanie = retry) i nie trafia do `tick`. Presentery (`lib/ui/presenters`, tylko `flutter/foundation`): `AppFlowPresenter` (efekt przed zmianą stanu: `onPlay` = `selector.lock`, `onRetry` = `session.restart`; `RunFailed` → `RunEnded(session.streak)`), `MenuPresenter` (`LoopDriven` — odpytuje selektor co klatkę, bo fallback żyroskopu nie ma zdarzenia), `HudPresenter` (timer ≥ 0 + okno; streak tylko w Flame, D-028), `SummaryPresenter` (`null` = ukryte). `BleLinkStatus` przeniesiony do `lib/core/input`. Bez blokady retry (decyzja użytkownika; wraca w R-020/R-023). Hook: `package:material_ui/` zakazany w presenterach.
- **Konsekwencje:** overlaye R-020 tylko renderują `state` i wołają intencje; `AppBootstrap.dispose` zwalnia presentery na końcu. Bramkowanie pętli gry bez testu (Flame) — do rozważenia czysta funkcja.

### D-031 · 2026-12-02 · [arch] [ui] [input] [config] [spec-change] Overlaye na presenterach, blokada retry, mikser tiltu
- **Kontekst:** R-020 — D-019 zakładał `overlayBuilderMap` + `game.overlays`, ale stan ekranów żyje już w presenterach (D-030); seryjny Push tuż po porażce przeskakiwał podsumowanie; puszczenie przycisku dotykowego zerowało trzymany klawisz (D-029).
- **Decyzja:** overlaye (menu, podsumowanie, HUD) w `Stack` nad polem gry w `GameScreen`, każdy przez `ValueListenableBuilder` na stanie presentera (decyzja użytkownika — jedno źródło prawdy, testy widgetów bez Flame); `GameScreen` zna tylko `ScreenBindings` (stany + intencje). Przyciski dotykowe (`TouchControlsOverlay`) w slocie `BottomPanel.controls` tylko przy `InputKind.virtual`. Nowe wymagane `round.retryLockSec` ∈ [0, 0.3) (asset 0.25, §4.1): `AppFlowPresenter` jest `LoopDriven`, uzbraja blokadę przy wejściu w podsumowanie i ignoruje retry (Push i tap), dopóki nie upłynie. `VirtualTiltMixer` (`lib/core/input`): kanały klawiatury i dotyku, cel = clamp sumy, `releaseTilt` dopiero gdy wszystkie puszczone. Retry od razu odświeża HUD (`HudPresenter.refresh`). Teksty UI po angielsku.
- **Konsekwencje:** brak sterowania overlayami z Flame — nowe ekrany dodaje się w `GameScreen`. `hud_overlay.dart` importuje `lib/game/streak_counter_layout.dart` (czyste stałe) — przy przenosinach `lib/ui/art` do neutralnego `lib/art` przenieść też układ licznika.

### D-032 · 2026-12-02 · [arch] [ui] Best Score
- **Kontekst:** R-021 — DoD: zapis tylko przy poprawie, uszkodzona wartość → 0, rekord w menu i podsumowaniu; zapis prefs jest asynchroniczny, a badge musi być natychmiast.
- **Decyzja:** `ScoreRepository` (`loadBest`/`saveBest`) + czysty `BestScoreBook` w `lib/core/persistence`: rekord w pamięci, `record(streak)` od razu zwraca `RecordResult`, zapisy łańcuchowo w tle tylko przy `streak > best` (remis nie jest rekordem — decyzja użytkownika); błąd zapisu → `onSaveError` (log; wyjątek z handlera połykany, łańcuch trwa), rekord w pamięci zostaje. `LocalScoreRepository` (klucz `score.best.v1`): brak/zły typ/ujemna/wyjątek → 0, uszkodzonej wartości nie czyści. `record` woła `AppFlowPresenter` jako efekt przejścia w `RunSummary` (raz na porażkę, przed powiadomieniem) i wystawia `lastRecord`; `SummaryPresenter` to czysty mapper. `MenuUiState.best` to migawka ze startu (do menu nie ma powrotu, D-016). Wszystkie napisy UI (także etykiety dostępności) w `lib/ui/text/ui_strings.dart` (`UiStrings`) — overlaye i widgety tylko je pobierają (decyzja użytkownika). Testy prefs na `InMemorySharedPreferencesAsync` (dev dep `shared_preferences_platform_interface`).
- **Konsekwencje:** przy dodaniu powrotu do menu odświeżać `best` z księgi. Nowe napisy dodawać tylko w `UiStrings`. Rekord nie ma górnego limitu (ręczna edycja localStorage zostanie przyjęta).
