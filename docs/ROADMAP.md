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

### R-001 [x] Ułożenie roadmapy technicznej — Etap S0
- **Cel:** rozpisać etapy S1+ na taski R-0NN (~100–250 linii diffu każdy) w tym pliku i ustawić kolejkę w STATUS.md.
- **Spec:** PROJECT_SPEC.md całość (jednorazowo).
- **DoD:** każdy task ma Cel/Spec/Pliki/DoD; pierwszy task S1 = scaffold Fluttera + `analysis_options.yaml` + CI szkic.
- **Decyzje:** D-004, D-005, D-006, D-007

## Etap S1 — Fundament

### R-002 [x] Scaffold Fluttera + lint + szkic CI — Etap S1
- **Cel:** pusty, uruchamialny projekt (Web + Android) ze ścisłą analizą statyczną i CI uruchamiającym analyze + test.
- **Spec:** §5 (struktura katalogów), §1 (stack)
- **Pliki:** pubspec.yaml, analysis_options.yaml, lib/main.dart, lib/app/app_env.dart, env.example.json, test/smoke_test.dart, .github/workflows/ci.yml, web/, android/
- **DoD:** `flutter create --platforms=web,android`; zależności: flame, flame_forge2d, universal_ble, sensors_plus, shared_preferences, http (wersje przypięte); `analysis_options` ścisły (strict-casts/inference/raw-types + lints); `dart analyze --fatal-infos` = 0; `flutter test` zielony; `flutter run -d chrome` pokazuje placeholder; CI: analyze + test na push/PR; hook Stop zaczyna działać (usunąć pułapkę ze STATUS).
- **Decyzje:** D-007

### R-003 [x] Prompty do generowania assetów AI — Etap S1
- **Cel:** `docs/ASSET_PROMPTS.md` z gotowymi promptami do każdego pliku z `docs/assets.txt` (spójny styl, top-down, łatwe wycięcie tła).
- **Spec:** docs/assets.txt, §2.1 (perspektywa), §5 (`assets/images/`)
- **Pliki:** docs/ASSET_PROMPTS.md
- **DoD:** blok „Style Bible” (styl, paleta HEX, oświetlenie z góry, kamera 90° ortho, brak cienia rzucanego na tło, brak tekstu/ramek) + wspólny negative prompt; per plik: rozmiar, kompozycja, prompt pozytywny; instrukcja tła do wycięcia (jednolite tło w kolorze nieobecnym w obiekcie, margines ≥ 8%); procedura identycznej sylwetki dla 3 stanów parówki (najpierw `sausage_cooked`, potem img2img/inpaint tego samego obrazu); checklist postprocessingu (usunięcie tła, przycięcie do rozmiaru, pivot w centrum, `flame_glow`/`smoke_puff` w bieli/skali szarości do tintowania); propozycja opcjonalnych assetów (iskra, gwiazdka burstu) — dodanie tylko za zgodą użytkownika.

## Etap S2 — Konfiguracja (data-driven)

### R-004 [x] GameConfig + walidacja + lokalny JSON — Etap S2
- **Cel:** niemutowalny `GameConfig` parsowany z JSON z czytelnymi błędami walidacji.
- **Spec:** §4, §4.1, §2.5
- **Pliki:** lib/config/game_config.dart, assets/config/grill_config.json, test/config/game_config_test.dart
- **DoD:** podmodele `HeatConfig/PhysicsConfig/DifficultyConfig/AntiCheatConfig` (sekcje `input`/`juice`/`audio` dochodzą w swoich taskach); `fromJson` zwraca wynik lub sealed błąd (brak pola, zły typ, wartość poza dziedziną, nieobsługiwany `schemaVersion`); `Range<double>` dla par `[d0, d1]`; testy: poprawny JSON z assetu, każdy rodzaj błędu, wartości brzegowe.

### R-005 [x] Repozytoria configu: live → cache → asset — Etap S2
- **Cel:** gra zawsze startuje z poprawnym configiem; live wygrywa, ostatni poprawny live jest cache'owany, asset to ostateczny fallback.
- **Spec:** §4; D-004
- **Pliki:** lib/config/config_repository.dart (`GameConfigRepository`, `ConfigSourceReader`, `ConfigCache`, `ConfigLoadResult`, `ConfigSource {live, cachedLive, bundled}`), lib/config/layered_config_repository.dart, lib/infrastructure/config/{asset_json_config_repository.dart, runtime_deck_config_reader.dart, prefs_config_cache.dart}, test/config/layered_config_repository_test.dart
- **Zależy od:** R-004
- **DoD:** testy na fake'ach: live OK → zapis do cache + `source=live`; live timeout / błąd HTTP / niepoprawny JSON → cache; cache pusty lub uszkodzony → asset; niepoprawny live nie nadpisuje cache; brak kluczy RuntimeDeck → od razu `bundled` bez zapytania sieciowego; timeout wstrzykiwany z bootstrapu.
- **Decyzje:** D-004, D-011
- **Uwagi:** plik assetu to `asset_config_reader.dart` (`AssetConfigReader`), nie `asset_json_config_repository.dart` — D-011.

## Etap S3 — Symulacja (czysty Dart)

### R-006 [x] DifficultyCurve — Etap S3
- **Cel:** numer parówki → `difficulty ∈ [0,1]` → parametry rundy.
- **Spec:** §2.5, §4.1 (`difficulty`)
- **Pliki:** lib/core/difficulty/difficulty_curve.dart, test/core/difficulty_curve_test.dart
- **Zależy od:** R-004
- **DoD:** `RoundParams` (targetMin/Max, timeLimit, noiseSpeed, flare interval/telegraph lub brak, damping); fala oddechu; clamp ≥ `maxRoundForFullScale`; testy: #1, #15, #30, #100, trend rosnący, brak Flare-Upów przed `flareUpStartRound`, zawsze `targetMin < targetMax`.
- **Uwagi:** fala oddechu przycinana do `[0,1]` tutaj, nie w parserze (D-010). Tabela §2.5 dla `d=0.5` (interwał `3.2 s`, `targetMin 0.80`) ≠ liniowy lerp zakresów §4.1 (`2.9 s`, `0.775`) — rozstrzygnięte: lerp (D-012).

### R-007 [x] HeatField + Flare-Upy — Etap S3
- **Cel:** deterministyczne (seed) 1D pole ciepła z dryfującym szumem i cyklem Telegraph → Active.
- **Spec:** §2.2
- **Pliki:** lib/core/simulation/heat_field.dart, test/core/heat_field_test.dart
- **Zależy od:** R-006
- **DoD:** wstrzykiwany `Random`; `tick(dt)`, `heatAt(x)` z interpolacją, `sampleSausage(x, halfWidth)`; read-only widok komórek do renderu; fazy flare jako sealed; testy: zakresy wartości, determinizm dla seeda, clamp na krańcach, pełny cykl flare, brak flare gdy wyłączone.

### R-008 [x] SausageCookModel + RoundRules — Etap S3
- **Cel:** wysmażanie, ocena raw/ideal/burnt, timer i powody porażki.
- **Spec:** §2.2 (próbkowanie), §2.3, §2.4
- **Pliki:** lib/core/simulation/sausage_cook_model.dart, lib/core/simulation/round_rules.dart, test/core/sausage_cook_model_test.dart
- **Zależy od:** R-007
- **DoD:** `CookGrade {raw, ideal, burnt}`, `FailReason {burnt, undercooked, timeout}`; burnt → natychmiastowy fail; Push < targetMin → undercooked; timeout; testy granic (`== targetMin`, `== targetMax` → ideal), duże `dt`.

### R-009 [x] Maszyny stanów App/Round — Etap S3
- **Cel:** sealed `AppState` (StartMenu | Playing | RunSummary) i `RoundState` (Spawning | Grilling | Packing | Failed) z jawnymi przejściami.
- **Spec:** §2.6, §5 (`core/state`)
- **Pliki:** lib/core/state/app_state.dart, lib/core/state/round_state.dart, test/core/state_machine_test.dart
- **DoD:** polityka niedozwolonych przejść ustalona w planie taska; exhaustive `switch` bez `default`; testy wszystkich przejść dozwolonych i niedozwolonych.

### R-010 [x] RunSession + zdarzenia domenowe — Etap S3
- **Cel:** czysty orkiestrator runu: `tick(dt, InputSnapshot)` składa difficulty + heat + cook + rules i emituje zdarzenia dla warstwy juice.
- **Spec:** §2.3–§2.5; D-006
- **Pliki:** lib/core/simulation/run_session.dart, lib/core/simulation/game_event.dart, test/core/run_session_test.dart
- **Zależy od:** R-006, R-007, R-008, R-009
- **DoD:** sealed `GameEvent` (`SausageSpawned`, `EnteredGoldenWindow`, `LeftGoldenWindow`, `FlareTelegraph`, `FlareActive`, `Packed(streak)`, `RunFailed(reason)`); pozycja parówki podawana z zewnątrz (fizyka zostaje w Forge2D); testy: scenariusz sukcesu, każdy rodzaj porażki, streak, restart resetuje stan.
- **Decyzje:** D-006

## Etap S4 — Wejście

### R-011 [x] ControllerInputSource + GestureDetector — Etap S4
- **Cel:** wspólny kontrakt wejścia i czysta detekcja Push/Tilt z surowego IMU.
- **Spec:** §3, §2.4
- **Pliki:** lib/core/input/controller_input_source.dart, lib/core/input/gesture_detector.dart, test/core/gesture_detector_test.dart
- **DoD:** `ControllerFrame`, `ControllerFeedbackState`, `InputSnapshot`; filtr dolnoprzepustowy tiltu, próg + cooldown Push (parametry w nowej sekcji `GameConfig.input`); testy: szum nie wyzwala Push, jeden impuls = jeden Push, tilt w `[-1,1]`.

### R-012 [x] Wirtualny kontroler (klawiatura + dotyk) — Etap S4
- **Cel:** domyślne sterowanie web/desktop: strzałki/A-D/przeciąganie = Tilt, Spacja/„PACK!” = Push.
- **Spec:** §3 pkt 3
- **Pliki:** lib/core/input/virtual_input_sink.dart, lib/infrastructure/input/keyboard_touch_input.dart, test/infrastructure/keyboard_touch_input_test.dart
- **Zależy od:** R-011
- **DoD:** UI woła wyłącznie interfejs `VirtualInputSink` (bez importu infrastructure); płynny powrót tiltu do 0; test emisji ramek.
- **Flame (D-019):** klawiatura przez mixin `KeyboardEvents` gry → `VirtualInputSink` (podpięcie w R-016); przyciski dotykowe jako overlay → ten sam sink; `keyboard_touch_input.dart` bez importu Flame.

### R-013 [x] Żyroskop telefonu + automatyczny wybór wejścia — Etap S4
- **Cel:** telefon z żyroskopem → gyro, reszta → wirtualny kontroler, połączone BLE → kontroler.
- **Spec:** §3 pkt 2; D-005
- **Pliki:** lib/infrastructure/input/phone_gyro_input.dart, lib/core/input/input_source_selector.dart, test/core/input_source_selector_test.dart
- **Zależy od:** R-011, R-012
- **DoD:** wstrzykiwane `InputCapabilities` (hasGyro, isMobile, bleAvailable); ~~uprawnienie DeviceMotion na iOS web~~ (iOS poza zakresem, D-021); brak próbek przez N ms → fallback na wirtualny; testy macierzy wyboru.
- **Decyzje:** D-005, D-021

### R-014 [x] BleImuPacketParser + kodowanie LED — Etap S4
- **Cel:** czysty parser 14-bajtowych ramek i enkoder stanu LED — kontrakt wspólny z firmware.
- **Spec:** §3 pkt 1
- **Pliki:** lib/core/input/ble_imu_packet_parser.dart, lib/core/input/ble_protocol.dart (UUID-y, stałe), test/core/ble_imu_packet_parser_test.dart
- **DoD:** little-endian, skala ×1000; testy: poprawna ramka, za krótka/za długa, skrajne int16/uint16, wrap `seqNum`, wykrycie zgubionych ramek.

### R-015 [x] BleTrikiSimulatorInput + flow łączenia — Etap S4
- **Cel:** przycisk „Podłącz kontroler (M5Stack)” łączy przez `universal_ble` (Android + Web Bluetooth) i przełącza wejście.
- **Spec:** §3 pkt 1; D-005
- **Pliki:** lib/infrastructure/input/ble_triki_simulator_input.dart, android/app/src/main/AndroidManifest.xml
- **Zależy od:** R-013, R-014
- **DoD:** skan z `withServices`; Notify → parser → `ControllerFrame`; Write Without Response dla LED; uprawnienia BLUETOOTH_SCAN/CONNECT; rozłączenie → powrót do domyślnego wejścia; `ImuGestureDetector.reset()` i `BleSeqTracker.reset()` przy każdym nowym połączeniu (D-018, D-022); ramki `SeqDuplicate`/`SeqStale` odrzucane przed detektorem (test: zduplikowana ramka nie daje drugiego Push); resync trackera po serii stale (reboot firmware); przycisk ukryty bez BLE (Safari/Firefox); test ręczny z firmware (R-028) lub emulatorem nRF Connect.

## Etap S5 — Grywalna pętla (na docelowych sprite'ach, D-014)

### R-016 [x] Composition root + Forge2DGame + ruch parówki — Etap S5
- **Cel:** parówka (sprite `sausage_raw`) turla się po ruszcie (`grill_bg_coals` + `grill_grate`) między bandami, sterowana Tiltem.
- **Spec:** §2.1, §5 (`app/`, `game/`), docs/assets.txt
- **Pliki:** lib/app/app_bootstrap.dart, lib/main.dart, lib/game/hotdog_forge_game.dart, lib/game/components/sausage_body_component.dart, lib/game/components/grill_background_component.dart, pubspec.yaml (assets)
- **Zależy od:** R-005, R-013
- **DoD:** Constructor DI w `AppBootstrap` (config → input → game); siła = `tilt * tiltForce`; damping/restitution z configu; ruch tylko w osi X; działa w Chrome z klawiaturą; sprite skalowany do wymiarów bryły z configu (nie odwrotnie), proporcje bryły zgodne z grafiką 256×512; ruszt nad węglami; poprawne skalowanie przy różnych proporcjach ekranu; przełączalny tryb debug (hitboxy Flame).
- **Flame (D-019):** `GameWidget` w `main`; `CameraComponent.withFixedResolution`/`visibleGameSize`; `images.loadAll` w `onLoad`; `HasGameReference`; nowe pole configu `maxFrameDt` (clamp `dt`); kolejność w `update` wg `docs/FLAME_GUIDELINES.md` §1.
- **Decyzje:** D-014
- **Uwagi (z R-005, D-011):** `LayeredConfigRepository(live: env.hasRuntimeDeck ? RuntimeDeckConfigReader(...) : null, …, liveTimeout: <stała bootstrapu>)`; bootstrap jest właścicielem `http.Client` i woła `close()` (timeout nie anuluje żądania); ręczny smoke live configu w Chrome (CORS dla `X-API-Key`).
- **Uwagi (z R-015, D-023):** `BleTrikiSimulatorInput(config, central: const UniversalBleCentral(), scanTimeout:, connectTimeout:)` — stałe bootstrapu, `scanTimeout` hojny (~30 s, na Web obejmuje okno wyboru urządzenia); `statusChanges`: `BleConnected` → `selector.onBleConnected()`, `BleDisconnected` → `selector.onBleDisconnected()`; `dispose()` przy zamknięciu. Ręczny test z M5Stack/nRF Connect przy R-028.

### R-017 [x] RunSession w grze + wizualizacja żaru — Etap S5
- **Cel:** gra tyka `RunSession`; 16 komórek żaru i wygląd parówki pokazują stan symulacji.
- **Spec:** §2.2, §2.3, docs/assets.txt
- **Pliki:** lib/game/components/coal_bed_component.dart, lib/game/hotdog_forge_game.dart, lib/game/components/sausage_body_component.dart
- **Zależy od:** R-010, R-016
- **DoD:** komponenty tylko czytają stan i reagują na `GameEvent` (zero reguł gry); żar = 16 instancji `flame_glow` z `BlendMode.plus`, jasność wg ciepła komórki; telegraph mruga, active świeci; cross-fade opacity `sausage_raw` → `sausage_cooked` → `sausage_burnt` wg doneness; debug-tekst doneness/czas/ciepło (w trybie debug).
- **Flame (D-019):** 16× `SpriteComponent` z `paint.blendMode = BlendMode.plus`; cross-fade przez `opacity` (`HasPaint`) liczone co klatkę, bez efektów-tweenów dla stanu ciągłego.
- **Decyzje:** D-014
- **Uwagi (z R-016, D-024):** usunąć `DifficultyCurve.paramsFor(1)` z `HotdogForgeGame.onLoad` — `linearDamping` parówki ustawiany z `session.params` przy każdej rundzie; `sausageX` = `body.position.x / (grillWidthM / 2)` (sprawdzić zakres oczekiwany przez `RunSession`); przy zmianie konstruktora gry rozważyć wąskie interfejsy `core` zamiast konkretnych `ActiveInputRouter`/`InputSourceSelector`.

### R-018 [x] Push → licznik, spawn, porażki — Etap S5
- **Cel:** kompletna pętla: pakowanie w złotym oknie, przelot do licznika w rogu, kolejna parówka, porażka kończy run.
- **Spec:** §2.4, §2.3
- **Pliki:** lib/game/components/{streak_counter,sausage_flight,sausage_sprites,sausage_body}_component.dart, lib/game/streak_counter_layout.dart, lib/game/hotdog_forge_game.dart
- **Zależy od:** R-017
- **DoD:** ~~bułka jako sprite `hotdog_bun_open`~~ → licznik streak (ikonka hot-doga + liczba) w prawym górnym rogu, parówka leci do niego i maleje, pop licznika po dolocie (D-028); przelot ~0.35 s (z configu), body wyłączone z fizyki na czas lotu; restart runu bez przeładowania gry (< 0.3 s); grywalne od początku do porażki.
- **Flame (D-019):** lot = `MoveEffect` + `EffectController(duration: z configu)`; restart = `RunSession.restart()` + reset body, bez przebudowy gry.
- **Decyzje:** D-014, D-028

### R-030 [x] Kadr gry 9:16 (letterbox) — Etap S5
- **Cel:** content gry zawsze 9:16 na każdej platformie (także Web); skaluje się do rozmiaru okna, reszta to puste tło strony.
- **Spec:** §2.1 (Kadr)
- **Pliki:** lib/app/*, lib/game/hotdog_forge_game.dart
- **DoD:** `GameWidget` (i przyszłe overlaye HUD) w kontenerze `AspectRatio(9/16)` wyśrodkowanym w oknie, dopasowanym „contain”; szerokie okno → pasy po bokach, wąskie/wysokie → pasy u góry/dołu; tło poza kadrem neutralne; kamera i węgle liczone względem kadru, nie okna; resize okna bez zniekształceń; sprawdzone w Chrome przy kilku proporcjach okna.
- **Uwagi:** mockup `art_src/look-reference.png` (1152×2048) jest 9:16 — HUD z R-020 projektowany pod ten kadr.
- **Decyzje:** D-026

### R-029 [x] Żar v2: shader węgli wg mockupu — Etap S5
- **Cel:** zastąpić rozciągnięte `flame_glow` shaderem, w którym żarzą się same węgle (szczeliny/krawędzie) wg pola ciepła, jak na `art_src/look-reference.png`.
- **Spec:** §2.2; D-025 (do zastąpienia)
- **Pliki:** shaders/coal_bed.frag, lib/game/components/coal_bed_component.dart, lib/game/view_mapping.dart, assets/images/ (nowy asset węgli), test/game/view_mapping_test.dart
- **Zależy od:** R-030 (asset 9:16 = kadr)
- **DoD:** jeden asset docelowy `art_src/raw/coals-burning.png` (1152×2048, kolorowy, rozżarzony); shader wyprowadza z niego wersję zimną (odbarwienie/przyciemnienie) i maskę „gorąca” piksela; ujawnianie żaru progiem zapłonu (najpierw czerwone szczeliny, żółte płomienie z assetu dopiero przy wysokim cieple) — bez widocznych pionowych pasów komórek; wolne migotanie szumem w czasie; telegraph = narastające rozżarzanie strefy, active = pełny żółty żar; 16 komórek w uniformach `vec4`; logika intensywności w czystym Darcie (`view_mapping.dart`, testy); stałe wyglądu w `lib/game`; brak alokacji `ColorFilter`/`Paint` co klatkę; działa na Web i Androidzie.
- **Flame (D-019):** `FragmentProgram.fromAsset` w `onLoad`, rysowanie `canvas.drawRect` z `Paint()..shader`.
- **Uwagi:** iskry/żarzące się drobiny w R-023 proceduralnie (`ParticleSystemComponent` + `ComputedParticle`), nie z `spark_sheet` — decyzja przy R-023.

## Etap S6 — UI (idiomatyczne MVP)

### R-031 [x] UI kit + układ: pole gry w ramie, panel dolny — Etap S6
- **Cel:** wizualne klocki UI z `art_src/raw/ui-elements` i układ ekranu wg mockupu (`art_src/look-reference.png`), zanim R-019/R-020 podepną dane.
- **Spec:** §2.1, §2.6; D-026 (do zmiany: ruszt nie wypełnia już całego kadru), D-028 (tło pod licznik, przycisk dźwięku)
- **Pliki:** assets/images/ui/*, lib/game/game_assets.dart, lib/app/game_frame.dart, lib/game/components/game_field_frame_component.dart, lib/ui/widgets/*, test/ui/widgets/*, test/game/*
- **Zależy od:** R-030, R-018
- **DoD:** 9-slice'y (`9slice_bar_generic`, `9slice_frame`, `game-field-frame`) bez cięcia plików — prostokąty środka jako stałe zmierzone w PNG (test wymiarów); kadr 9:16 = pole gry (ruszt przycięty w pionie, metalowa rama na krawędziach) + stały panel dolny; przyciski z efektem wciśnięcia (zapadnięcie + lekkie ściemnienie); przełącznik dźwięku on/off (off = mniejszy i przyciemniony; samo wyciszanie w R-025); tło pod licznik streak; stałe układu w `lib/game`/`lib/ui`, nie w `GameConfig`.
- **Uwagi:** dodany 2026-12-02 na prośbę użytkownika (nowe assety UI); panel zawsze widoczny, układ stały niezależnie od wejścia.

### R-019 [x] Presentery Menu / HUD / Summary + przepływ AppState — Etap S6
- **Cel:** czyste presentery z `ValueNotifier<UiState>` sterowane `AppState` i `GameEvent`.
- **Spec:** §2.6; §5 (`ui/presenters`)
- **Pliki:** lib/ui/presenters/{menu_presenter.dart, hud_presenter.dart, summary_presenter.dart}, test/ui/presenters/*_test.dart
- **Zależy od:** R-009, R-010
- **DoD:** niemutowalne UiState; menu pokazuje źródło configu (`LIVE • RuntimeDeck` / `CACHED` / `LOCAL`) i aktywne wejście; testy mapowania zdarzeń → UiState; zero importów Material/Flame (hook).

- **Uwagi (z R-016, D-024):** rozważyć przeniesienie timeoutów bootstrapu (live config 3 s, sonda BLE 2 s, skan 30 s, connect 10 s) do `GameConfig.input` — wymaga decyzji (D-023 wybrał stałe bootstrapu); przycisk BLE woła `connect()` przed `selector.lock()`.
- **Uwagi (z R-018, D-028):** usunąć tymczasowe „Push w `Failed` → `restartRun()`” z `HotdogForgeGame.update` (Retry z Summary woła `restartRun()`); regułę „kiedy parówka może się toczyć” (`_canRoll`) przenieść do `RunSession`/`RoundState`; nowe reakcje na `GameEvent` wydzielić z `HotdogForgeGame._onEvent` (klasa ~190 linii).
### R-020 [x] Overlaye + kontrolki ekranowe — Etap S6
- **Cel:** głupie widgety: menu, HUD (pasek wysmażenia ze złotym oknem, timer, streak), podsumowanie, przyciski dotykowe.
- **Spec:** §2.6
- **Pliki:** lib/ui/overlays/{start_menu_overlay.dart, hud_overlay.dart, summary_overlay.dart, touch_controls_overlay.dart}
- **Zależy od:** R-019, R-012
- **DoD:** PLAY / Push startuje; TAP/PUSH TO RETRY < 0.3 s; kontrolki dotykowe tylko przy wirtualnym wejściu; czytelne na 360 px i desktopie.
- **Flame (D-019):** overlaye przez `GameWidget.overlayBuilderMap` + `game.overlays.add/remove`.
- **Uwagi (z R-018, D-028):** licznik streak jest już w Flame (`StreakCounterComponent`, prawy górny róg) — HUD go nie dubluje; dołożyć pod licznik ramkę/tło, żeby tekst nie wisiał nad polem gry; ograniczyć szerokość liczby (3+ cyfry rosną w lewo); przycisk dźwięku z mockupu koliduje z rogiem — przenieść.
- **Uwagi (z R-019):** presentery gotowe w `AppBootstrap` (`flow`, `menu`, `hud`, `summary`) — overlaye tylko renderują ich `state` i wołają intencje (`playTapped`, `connectBleTapped`, `retryTapped`); `GameScreen` ma przejść z `HudPreview` na `hud.state` (wymaga dopisania parametru w `test/app/game_screen_test.dart`). Sprawdzić przypadkowy retry seryjnym Pushem tuż po porażce — jeśli realny, opóźnienie akceptacji retry z configu (< 0.3 s) albo po animacji porażki z R-023. Z review R-019: brak testu bramkowania `HotdogForgeGame.update` (`!isRunning` ⇒ bez `tick`/tiltu, Push tylko do `onIdlePush`, kolejność obserwatorów) — rozważyć wydzielenie do czystej funkcji; HUD przez 1 klatkę po retry pokazuje stare wartości (do pierwszego `onRunTick`).
- **Uwagi (z R-031, D-029):** widgety HUD/kontrolek już są (`lib/ui/widgets`, `GameScreen`) — podmienić `HudPreview` na dane z presentera; ukrywać przyciski przy BLE/żyroskopie (panel zostaje); arbitraż klawiatura + dotyk na wspólnym `VirtualInputSink` (puszczenie przycisku nie może zerować trzymanego klawisza); `precacheImage` dla panelu/9-slice'ów (pierwsza klatka bez tła); nazwać proporcje w `cook_progress_bar.dart`, `TimerBadgeLayout` obok `StreakCounterLayout`; rozważyć przeniesienie `lib/ui/art` do neutralnego `lib/art`.

### R-021 [x] Best Score — Etap S6
- **Cel:** trwały rekord i badge NEW RECORD.
- **Spec:** §2.6, §5 (`core/persistence`)
- **Pliki:** lib/core/persistence/score_repository.dart, lib/infrastructure/persistence/local_score_repository.dart, test/infrastructure/local_score_repository_test.dart
- **Zależy od:** R-019
- **DoD:** zapis tylko przy poprawie; uszkodzona wartość → 0; rekord w menu i podsumowaniu.

## Etap S6.5 — Balans: dynamika rozgrywki (D-034)

### R-032 [x] Losowe, zwężające się okno wysmażenia — Etap S6.5
- **Cel:** złote okno na każdej parówce ma losową pozycję w `[0.65, 0.90]` i szerokość z pasma zależnego od `d` (start ~21–25%, cap ~4–9%), zamiast stałego przesuwania granic ku 100%.
- **Spec:** §2.5, §4.1 (`difficulty`) — do aktualizacji w tasku
- **Pliki:** lib/config/difficulty_config.dart, lib/core/difficulty/difficulty_curve.dart, lib/core/simulation/run_session.dart, assets/config/grill_config.json, test/config/*, test/core/difficulty/*
- **DoD:** `targetMinRange`/`targetMaxRange` zastąpione przez `windowBounds` + pasma szerokości (start/koniec) z walidacją krzyżową (najszersze okno mieści się w granicach); `DifficultyCurve` losuje okno wstrzykniętym `Random` (deterministycznie przy tym samym seedzie — pod R-026); fala oddechu i `roundTimeLimitRangeSec` bez zmian; testy rozkładu (granice, szerokości, zwężanie z `d`); przepisanie dotychczasowych testów okna za zgodą (zmiana spec).
- **Decyzje:** D-034, D-035, D-012

### R-033 [x] Kapiący tłuszcz: płonąca plama pod stojącą parówką — Etap S6.5
- **Cel:** parówka stale kapie tłuszczem; postój ≥ ~1–1.5 s zapala komórki pod nią (silny, ale ograniczony mnożnik ciepła), plama dogasa 1–2 s po odjechaniu; z każdą parówką w runie kapie szybciej i mocniej, do capa.
- **Spec:** §2.2, §2.5, §4.1 (nowe pola) — do aktualizacji w tasku
- **Pliki:** lib/core/simulation/grease_field.dart (nowy), lib/core/simulation/heat_field.dart, lib/core/simulation/run_session.dart, lib/core/simulation/game_event.dart, lib/config/*, lib/game/juice/*, assets/config/grill_config.json, test/core/simulation/*
- **Zależy od:** R-032 (wspólne strojenie okna i mnożnika)
- **DoD:** deterministyczny `GreaseField` (bez losowości: tylko pozycja + `dt`) mnożony w `HeatField._recompute`, więc żar/para renderują się same, a wysmażenie zostaje w jednym modelu ciepła (pod R-026); progi zapłonu, dogasanie, mnożnik i skalowanie po runie w configu z capem; event zapłonu → `JuiceDirector`; testy: postój zapala, ruch nie zapala, dogasanie w czasie, cap nie przekroczony, reset między runami.
- **Uwagi:** cel balansu — postój to opłacalny „boost” dla kontrolującego gracza (odjazd / szybki Push), ale długofalowo prowadzi do spalenia; nie ×5. Sprawdzić osiągalność najwęższego okna przy capie mnożnika.
- **Decyzje:** D-034

## Etap S7 — Juice, grafika, audio

### R-022 [-] Sprite'y zamiast placeholderów — Etap S7
- **Cel:** grafiki z `assets/images/` w grze.
- **Uwagi:** porzucony — zakres wchłonięty przez R-016 (tło, ruszt, parówka, skalowanie), R-017 (żar `flame_glow`, cross-fade parówki) i R-018 (bułka). Sprite'y efektów (`smoke_puff`, `spark_sheet`, `burst_star`) zostają w R-023.
- **Decyzje:** D-014

### R-023 [x] VfxManager: cząsteczki, shake, hitstop — Etap S7
- **Cel:** para, dym, iskry, burst przy pakowaniu, screen shake na flare, hitstop + squash & stretch przy sukcesie, złoty połysk w oknie, rotacja sprite'a od `vx`.
- **Spec:** §2.2, §2.3, §2.4; D-006, D-009
- **Pliki:** lib/game/components/vfx_manager.dart, lib/game/components/sausage_body_component.dart, lib/config/game_config.dart (sekcja `juice`)
- **Zależy od:** R-022
- **DoD:** efekty wyzwalane wyłącznie przez `GameEvent`; intensywności w `GameConfig.juice` (w tym `stepTime` animacji `spark_sheet` i parametry `burst_star` — D-009); limit liczby cząsteczek/emiterów z configu, stabilne FPS na web mobile.
- **Flame (D-019):** `ParticleSystemComponent`, `SpriteAnimationComponent`, shake jako efekt na `camera.viewfinder`, hitstop przez `timeScale` (`HasTimeScale`), squash & stretch przez `ScaleEffect`.
- **Uwagi (z R-020, D-031):** podsumowanie ignoruje retry przez `round.retryLockSec` bez wizualnej podpowiedzi — rozważyć wejście podsumowania z animacją / przygaszony napis na czas blokady; ułamki układu overlayów nadal w plikach widgetów (kolory już w `UiPalette`).

### R-024 [x] Juice UI + haptyka + LED — Etap S7
- **Cel:** pop licznika, pulsowanie złotego okna i strefy zagrożenia, animacje podsumowania, wibracje i LED kontrolera.
- **Spec:** §2.6, §3 (LED)
- **Pliki:** lib/ui/overlays/*, lib/ui/presenters/*, lib/app/app_bootstrap.dart
- **Zależy od:** R-020, R-023, R-015
- **DoD:** `sendHapticOrLedState` odzwierciedla idle/cooking/sweet_spot/danger; `HapticFeedback` na Androidzie; animacje nie opóźniają retry.
- **Uwagi (z R-023, D-033):** podpowiedź blokady retry (`round.retryLockSec`) — wejście podsumowania z animacją / przygaszony napis na czas blokady; haptyka może słuchać `VfxCue` z `JuiceDirector`; ułamki układu overlayów nadal w plikach widgetów.

### R-025 [x] Audio SFX — Etap S7
- **Cel:** skwierczenie (głośność ∝ ciepło), buchnięcie flare, pakowanie, porażka, nowy rekord.
- **Spec:** — (rozszerzenie scope, D-007)
- **Pliki:** lib/infrastructure/audio/sfx_player.dart, lib/core/audio/sfx_port.dart, assets/audio/*, assets/audio/CREDITS.md, lib/config/game_config.dart (sekcja `audio`)
- **Zależy od:** R-023
- **DoD:** `flame_audio`; SFX wyzwalane przez `GameEvent`; odblokowanie audio po pierwszym geście na web; mute w menu; licencje dźwięków w CREDITS.
- **Flame (D-019):** `AudioPool` dla krótkich SFX, `FlameAudio.bgm` dla pętli skwierczenia.
- **Decyzje:** D-007
- **Uwagi (z R-018):** SFX pakowania w `HotdogForgeGame._onSausageArrived` (dolot do licznika), nie na `Packed`.

### R-036 [x] UI pass: ekran startowy i ekran porażki wg mockupów — Etap S7
- **Cel:** start i fail wyglądają jak `art_src/ui-screens/start-screen-new.png` / `fail-screen-new.png`.
- **Spec:** — (polish UI, decyzja użytkownika)
- **Pliki:** lib/ui/overlays/start_menu_overlay.dart, lib/ui/overlays/summary_overlay.dart, lib/ui/widgets/{framed_screen,grill_button,stroked_text,highlighted_text}.dart, lib/ui/text/{ui_strings,ui_typography}.dart, lib/ui/art/ui_palette.dart, lib/app/game_screen.dart, assets/fonts/* (Rubik, OFL)
- **Zrobione:** font Rubik (Medium/Bold/Black, bundlowany, też w HUD i liczniku Flame); oba ekrany na pełnym ekranie z własną ramką `field_frame` i scrimem zakrywającym panel (scrim wchodzi pod ramkę, żeby nic nie prześwitywało); HUD ukryty poza `Playing`/`RunEnding`; tekst z konturem/gradientem/poświatą, przyciski rysowane kodem (ember z wargą, outlined); teksty po polsku; z menu wyleciały BEST, „Push to start” i linia statusu, z fail podpowiedź „push”; `BarButton` usunięty. Bez nowych testów (widoki).

## Etap S8 — Kontroler Triki, firmware, CI/CD (D-039)

### R-026 [-] Telemetria + AntiCheatValidator — Etap S8
- Porzucone decyzją użytkownika (D-039). Sprzątanie resztek (`antiCheat` w configu/specu) → R-035.

### R-028 [x] Firmware M5Stack Atom Matrix jako „Triki-mimic” (PlatformIO) — Etap S8
- **Cel:** Atom Matrix na BLE wygląda i nadaje jak kontroler Żabka Triki, więc gra obsługuje go tak samo jak oryginał. Po stronie gry Triki to profil bazowy, a M5Stack tylko go udaje.
- **Źródło protokołu:** https://github.com/Piwencjusz/zabka-triki-hardware (README, sekcja o protokole BLE; analiza autorów, niezweryfikowana na urządzeniu).
- **Spec:** §3 pkt 1 (do przepisania w R-034)
- **Pliki:** firmware/platformio.ini, firmware/src/main.cpp, firmware/include/triki_protocol.h, firmware/README.md
- **DoD:**
  - Nazwa w advertisingu zawiera `Triki`, np. `Triki-M5`. Ma się mieścić w pakiecie advertisingu razem z UUID usługi, ewentualnie w scan response.
  - NimBLE z Nordic UART Service. Usługa `6e400001-b5a3-f393-e0a9-e50e24dcca9e`, RX (Write / Write Without Response) `6e400002-…`, TX (Notify) `6e400003-…`.
  - Streaming rusza dopiero po zapisie na RX komendy startowej `20 10 00 D0 07 68 00 03`. Do tego czasu urządzenie milczy, jak Triki.
  - Ramka TX ma 14 B: nagłówek `22 00`, potem `int16` LE kolejno gyroX, gyroY, gyroZ, accelX, accelY, accelZ.
  - Skala jak w Triki: 131 LSB/(°/s) i 2048 LSB/g. MPU6886 ustawiony na ±250 dps i ±16 g, więc surowe wartości mają tę samą skalę.
  - Osie przemapowane tak, żeby trzymanie Atoma odpowiadało trzymaniu Triki. Mapowanie opisać w README firmware'u.
  - Częstotliwość ok. 100 Hz (Triki ok. 104 Hz, ramki przychodzą seriami). Dopuszczalne kilka ramek w jednym oknie połączenia.
  - LED: rozszerzenie spoza protokołu Triki. Na RX osobny opcode (np. `0xF0` + bajt stanu 0..3) zmienia kolor matrycy 5×5: 0 niebieski, 1 pomarańczowy, 2 zielony, 3 czerwony. Nieznane komendy firmware ignoruje.
  - Przycisk Atoma (opcjonalnie): lokalny test LED/IMU. Nie dodaje pól do ramki, żeby nie odbiegać od formatu Triki.
  - Po rozłączeniu urządzenie wraca do advertisingu, a streaming się zatrzymuje.
  - Ręczny test: nRF Connect / Chrome `about:bluetooth-internals` widzi nazwę z `Triki`, po komendzie startowej przychodzą ramki `22 00`.
- **Decyzje:** D-039

### R-034 [x] Gra: profil BLE Triki + działający „Connect controller” na Web — Etap S8
- **Cel:** na Web (Chrome/Edge, GitHub Pages) menu zawsze pokazuje „CONNECT CONTROLLER”. Gra łączy się z urządzeniem z `Triki` w nazwie, czyli z oryginalnym Triki albo Triki-mimic z R-028, i steruje nim parówką.
- **Spec:** §3 (przepisać na protokół Triki), §2.4 (gesty)
- **Pliki:** lib/core/input/{ble_protocol.dart, ble_imu_packet_parser.dart, ble_frame_decoder.dart, ble_seq_tracker.dart, input_source_selector.dart}, lib/infrastructure/input/{ble_central.dart, ble_triki_simulator_input.dart, input_capabilities_probe.dart}, ich testy, PROJECT_SPEC.md §3
- **Zależy od:** R-028 do testów na sprzęcie. Parser i flow da się zrobić wcześniej na testach jednostkowych.
- **DoD:**
  - **Przycisk Web:** zdiagnozować, dlaczego `canOfferBle` bywa `false`. Podejrzani: `getBluetoothAvailabilityState` przekracza timeout albo zwraca `unsupported`/`unknown` w Chrome, `lock()` przed menu, `bleTimeout` w configu. Na Web przycisk opierać na samym `navigator.bluetooth` (bez stanu adaptera), a błędy pokazywać dopiero po kliknięciu. Bez Web Bluetooth (Firefox/Safari) przycisk ukryty albo wyłączony z podpowiedzią.
  - **Skan:** filtr `namePrefix: 'Triki'` i NUS w `optionalServices`, bo Triki może nie ogłaszać UUID usługi, a Web Bluetooth wymaga usługi w optional, żeby ją potem otworzyć. Na Androidzie ten sam filtr po nazwie.
  - **Sesja:** connect → discover NUS → subscribe TX → zapis komendy startowej na RX. Po rozłączeniu bez zmian względem R-015, czyli fallback i RECONNECT.
  - **Parser:** ramka `22 00` + 6×`int16` LE. Przelicza na g (÷2048) i rad/s (÷131 → °/s → rad/s). Ramki z innym nagłówkiem albo długością ignoruje bez błędu. Kilka ramek w jednej notyfikacji, o ile wystąpią, tnie po 14 B.
  - **Czas i kolejność:** protokół Triki nie ma `timestamp`/`seqNum`, więc liczy je z czasu przyjścia. `BleSeqTracker` usunąć albo zastąpić licznikiem lokalnym.
  - **Gesty:** tilt i Push z osi Triki. Progi i mapowanie osi w `input` w configu, nic na sztywno. Kalibracja na Triki-mimic.
  - **LED:** zapis opcode `0xF0`+stan tylko do urządzenia, które go obsługuje (nazwa `Triki-M5`). Do oryginalnego Triki nic poza komendą startową. Sposób wykrycia do uzgodnienia w planie.
  - Testy: parser (poprawne, krótkie, zły nagłówek, sklejone ramki), skala, filtr nazwy, sekwencja startowa (fake central), widoczność przycisku na Web.
  - Ręczny test w Chrome na Triki-mimic, a jeśli się da, na oryginalnym Triki.
- **Decyzje:** D-039

### R-035 [x] Usunięcie Anti-Cheat z configu i specu — Etap S8
- **Cel:** zero martwego kodu po porzuceniu R-026.
- **Spec:** §1, §2.6, §4.1 (`antiCheat`)
- **Pliki:** lib/config/{anti_cheat_config.dart, game_config.dart, input_config.dart}, assets/config/grill_config.json, test/config/game_config_test.dart, PROJECT_SPEC.md
- **DoD:** sekcja `antiCheat` usunięta z JSON, §4.1 i `GameConfig`. Zmiana testów configu jest uzasadniona zmianą specu (zgoda: D-039). Do ustalenia: czy live config z polem `antiCheat` ma być tolerowany. Notatka o wklejeniu nowego JSON do RuntimeDeck. Można zrobić razem z R-034, jeśli diff się zmieści.
- **Decyzje:** D-039

### R-027 [x] CI/CD: Web → GitHub Pages + APK + README — Etap S8
- **Cel:** push na `master` publikuje grę (D-048; bez APK); README prezentuje projekt rekruterom.
- **Spec:** §5 (`ci_deploy.yml`)
- **Pliki:** .github/workflows/ci_deploy.yml, README.md
- **Zależy od:** R-020, R-034
- **DoD:** analyze → test → build web (`--dart-define` z GitHub Secrets, `--base-href`) → Pages. APK jako artefakt jest opcjonalny, bo priorytetem jest Web (D-039). README: GIF/wideo, diagram warstw, opis BLE (zgodność z Triki) i firmware'u, uruchomienie lokalne, jak podłączyć Triki w Chrome.

## Etap S9 — Poprawki z playtestu na telefonie (2026-12-02)

### R-038 [x] Playtest: ekran nie gaśnie, szybsza trudność, Push bez menu/retry, układ dolnego panelu — Etap S9
- **Cel:** poprawki z testu wersji Web na telefonie z kontrolerem Triki-mimic (przez tunel cloudflared).
- **Spec:** §2.5 (krzywa trudności), §2.6 (przepływ ekranów: dziś PLAY „lub gest Push” i „TAP / PUSH TO RETRY” — do zmiany)
- **Pliki:** lib/app/, lib/infrastructure/ (wake lock), assets/config/grill_config.json (`difficulty`), lib/ui/overlays/ (menu, podsumowanie, HUD/dolny panel), lib/ui/presenters/, lib/core/ (jeśli Push jest mapowany na intencje UI), ich testy, PROJECT_SPEC.md §2.5/§2.6
- **Zależy od:** —
- **DoD:**
  - **Ekran nie gaśnie:** w trakcie gry na Web na telefonie ekran gaśnie. Screen Wake Lock API (`navigator.wakeLock.request('screen')` przez `dart:js_interop`, import warunkowy jak w `web_bluetooth_api_*`), ponowne pobranie po powrocie karty na pierwszy plan (`visibilitychange`), zwolnienie poza rundą albo dopiero po wyjściu z gry — do ustalenia w planie. Na Androidzie natywnym ewentualnie `wakelock_plus` (nowy pakiet = zgoda użytkownika).
  - **Trudność rośnie za wolno:** na spokojnie robi się 15+ parówek. Przyspieszyć krzywą (np. poziom mistrzowski wcześniej niż przy 30+ albo ostrzejsze keyframe'y) — tylko przez `difficulty` w configu i §2.5, bez liczb w kodzie. Zmiana testów krzywej tylko jako skutek jawnej zmiany specu.
  - **Push nie robi RETRY:** gest Push na ekranie porażki natychmiast restartuje i pomija podsumowanie. Retry tylko dotykiem/klawiszem.
  - **Push nie startuje z menu:** start gry tylko przyciskiem PLAY (nie gestem).
  - **Dolny panel:** pasek wysmażenia na większą szerokość dolnego panelu; przycisk mute przenieść do narożnika, pod jeden z liczników (punktów albo czasu).
  - Testy: Push nie zmienia stanu na ekranie menu i porażki (presenter/flow), wake lock: pobranie/zwolnienie przez fake API.
- **Decyzje:** nowy wpis D-0xx (zmiana §2.6: Push tylko w rozgrywce).

### R-039 [x] Sprite'y parówek: usunięcie zielonej poświaty z wycięcia (kodowo) — Etap S9
- **Cel:** usunąć zielone obwódki (halo po kluczowaniu zieleni w GIMP-ie) z krawędzi sprite'ów parówki.
- **Spec:** —
- **Pliki:** assets/images/sausage_raw.png, sausage_cooked.png, sausage_burnt.png (sprawdzić też hotdog_bun_open.png), nowe narzędzie w `tool/` (np. skrypt Dart z pakietem `image` jako dev_dependency albo Python/Pillow — do uzgodnienia), oryginały w `art_src/` jako backup
- **Zależy od:** —
- **DoD:** jednorazowe przetworzenie offline, nie w runtime: despill (kanał G ograniczony do max(R, B) przy krawędzi), odcięcie/erozja półprzezroczystych pikseli z dominującą zielenią, ewentualnie 1 px wygładzenia alfy. Skrypt powtarzalny (`tool/…`), oryginały zachowane. Porównanie przed/po na ciemnym i jasnym tle oraz w grze na ruszcie; rozmiar i pivot sprite'ów bez zmian.

### R-042 [x] Poprawki po wdrożeniu na Pages — Etap S9
- **Cel:** domyślny favicon Fluttera, poświata tytułu ucinana na desktopie, ekran gaśnie na menu, myląca nazwa gestu „push”, „—” w README.
- **Spec:** —
- **Pliki:** web/, README.md, lib/main.dart, lib/ui/overlays/loading_overlay.dart, lib/app/app_bootstrap.dart, lib/infrastructure/platform/screen_wake_keeper.dart, lib/ui/text/ui_strings.dart
- **Zależy od:** R-027, R-038, R-040
- **DoD:** favicon + ikony PWA z hot-doga, tytuł karty „Hot-Dog Grill Rush”; ekran ładowania nad ramką 9:16 (poświata nieprzycinana); wake lock od załadowania + ponawiany przy geście; etykieta „Szarpnij w górę”.

### R-041 [x] Wydajność wejścia ekranu porażki (UI) — Etap S9
- **Cel:** po R-037 gra trzyma 59–60 FPS na telefonie, ale wejście ekranu porażki zbija do ~52 FPS (`?fps`, release, Chrome Android).
- **Spec:** —
- **Pliki:** lib/ui/widgets/stroked_text.dart, lib/ui/overlays/summary_overlay.dart, lib/ui/widgets/framed_screen.dart, lib/ui/art/ui_palette.dart
- **Zależy od:** R-037
- **DoD:** najpierw pomiar tymczasowymi przełącznikami URL (jak `?nocoals` w R-037), który element kosztuje; podejrzani: `ShaderMask` + rozmyty cień `glow` w `StrokedText` (co klatkę, bo gra pod spodem się rusza), `FadeTransition`/`ScaleTransition` per linia wjazdu, pełnoekranowy gradient scrimu. Poprawka bez zmiany wyglądu (np. wypieczony gradient/cień, `RepaintBoundary`), cel ≥ 58 FPS na ekranie porażki; spalona parówka dalej przebija przez scrim.

### R-040 [x] Ekran ładowania z sygnałem gotowości — Etap S9
- **Cel:** gra wchodzi skokowo (elementy UI pojawiają się po kolei); start ma być zakryty do pełnej gotowości.
- **Spec:** —
- **Pliki:** lib/app/, lib/ui/overlays/, lib/game/hotdog_forge_game.dart, lib/game/components/vfx_layer.dart, coal_bed_component.dart
- **Zależy od:** —
- **DoD:** ekran ładowania (styl UI kitu) do momentu, gdy gra zgłosi gotowość: assety, wypiekanie poświaty/szumu żaru, rozgrzewka VFX z jawnym sygnałem końca zamiast licznika 30 klatek (`VfxLayer._warmUpFrames`, rozwiązanie tymczasowe z R-037); ewentualnie rozgrzewka tekstur parówki, jeśli pierwsze spalenie nadal zacina. Bez zmiany czasu do PLAY ponad potrzebę.

## Opcjonalne — tylko gdy zajdzie potrzeba

### R-037 [x] (opcjonalne) Optymalizacja VFX: pula cząsteczek + tańszy żar — Etap opcjonalny
- **Cel:** zapas wydajności na słabszym sprzęcie (telefon, przeglądarka mobilna). Na desktopie w release stałe 60 FPS (2026-12-02), więc **nie robić bez potwierdzonych spadków** (pomiar: release + F3 przy wyłączonym F4).
- **Pomiar 2026-12-03 (spadek potwierdzony):** telefon, Chrome, build release przez tunel, licznik „frame rendering stats” z DevTools: w grze 45–52 FPS, przy wejściu ekranu porażki (płomienie spalenia + dym + nakładka) spadek do 39 FPS, max 53. Najpierw nagranie Performance (CPU vs GPU) i próba z mniejszym `juice.maxParticles`/`burnFlamesPerSec`/`burntSmokeCount` przez live config.
- **Spec:** —
- **Pliki:** lib/game/components/vfx_manager.dart, spark_particles.dart, vfx_particles.dart, budgeted_particles.dart, lib/game/juice/particle_budget.dart, shaders/coal_bed.frag
- **Zależy od:** —
- **DoD:** zmierzony spadek na urządzeniu docelowym (DevTools Performance: CPU vs GPU), potem w kolejności zysku:
  - Stały komponent na typ efektu z pulą cząsteczek w tablicach (cap z `maxParticles`) zamiast `ParticleSystemComponent` na każdą emisję; brak alokacji `Paint`/`Color`/domknięć per cząsteczka w trakcie gry.
  - Rysowanie jednym wywołaniem `Canvas.drawAtlas` z gotowych sprite'ów (płomień, iskra, kłąb dymu) zamiast `drawCircle` z gradientem i `BlendMode.plus` per cząsteczka.
  - Płomienie tłuszczu: jeden emiter na płonącą strefę zamiast emisji per komórka ciepła (dziś zapychają `maxEmitters` i wypierają iskry Flare-Upa); ewentualnie mniejsze `greaseFlamesPerSec`/`burnFlameSizeM`/`flareFlashSizeM` w configu.
  - `coal_bed.frag`: poświata `haloAt` (12 próbek/piksel) policzona raz przy ładowaniu jako rozmyta maska → 1 próbka.
  - Wygląd efektów bez zmian wobec obecnego (porównanie na zrzutach).

## Etap S10 — Po wdrożeniu (opcjonalne, 2026-12-03)

### R-043 [ ] (opcjonalne) Drobne refaktory z uwag review — Etap S10
- **Cel:** zamknąć odłożone drobne refaktory bez zmiany zachowania gry.
- **Spec:** —
- **Pliki:** lib/game/hotdog_forge_game.dart, lib/ui/art/, lib/app/
- **DoD:** wąskie interfejsy `core` w konstruktorze gry zamiast konkretnych `ActiveInputRouter`/`InputSourceSelector`; ewentualne przeniesienie `lib/ui/art` → `lib/art` (sprawdzić hook granic warstw); bramkowanie pętli gry jako czysta funkcja z testem (D-030); ułamki układu overlayów nazwane obok `UiPalette`. Analyze + testy zielone, gra działa jak przed zmianą.

### R-044 [ ] (opcjonalne) Audio: sugestie z review — Etap S10
- **Cel:** domknąć sugestie z review R-025 (D-038).
- **Spec:** §4.1 (sekcja `audio`)
- **Pliki:** lib/config/audio_config.dart, lib/core/audio/sfx_port.dart, lib/infrastructure/audio/flame_audio_output.dart
- **DoD:** górny limit walidacji `maxVoicesPerCue` w parserze configu (test); rozdzielenie `AudioOutput` na SFX i muzykę tylko jeśli uprości kod.

### R-045 [ ] (opcjonalne) Test z oryginalnym Triki — Etap S10
- **Cel:** potwierdzić działanie gry z oryginalnym kontrolerem Żabka Triki (dotąd tylko Triki-mimic na M5Stack, D-041).
- **Spec:** §3
- **Pliki:** lib/infrastructure/input/ble_triki_simulator_input.dart, lib/core/input/, assets/config/grill_config.json
- **DoD:** połączenie w Chrome, tilt i Push działają; jeśli notyfikacje niosą serie ramek z `dt = 0`, rozłożyć ich czasy wstecz co okres ramki (nowe pole w `input`, D-041); oś/odwrócenie tiltu dobrane w configu.
