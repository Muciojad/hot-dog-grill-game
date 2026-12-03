# Flame — guideline projektu (D-019)

> Czytaj przy taskach w `lib/game/`, `lib/ui/overlays/` i `lib/app/` (R-012, R-016+). `lib/core` i `lib/config` zostają czystym Dartem — Flame ich nie dotyka.

## 1. Podział odpowiedzialności
- `lib/core` = model (czysty Dart, testy jednostkowe, deterministyczny `dt` i `Random(seed)`).
- `lib/game` = Flame: pętla, fizyka Forge2D, rysowanie, efekty. Komponent **nie podejmuje decyzji gry** — czyta stan z `core` albo reaguje na `GameEvent` (D-006, D-014).
- **Jedno miejsce tykania symulacji** — `HotdogForgeGame.update(dt)`:
  1. `dtc = min(dt, config.maxFrameDt)` (clamp zakładany przez D-013/D-015/D-017),
  2. `input = latch.take()`,
  3. siła tiltu na ciało parówki,
  4. `events = session.tick(dtc, sausageX: sausage.normX, push: input.push)`,
  5. rozesłanie eventów (komponenty, VFX, presentery, `AppState`),
  6. `super.update(dtc)` (krok świata Forge2D + dzieci).
- Zakaz `Timer.periodic`, `Ticker`, `Future.delayed`, własnych pętli i `setState` co klatkę do logiki gry.

## 2. Struktura gry
- `HotdogForgeGame extends Forge2DGame` — ma `world` i `CameraComponent`. Obiekty sceny → `world.add(...)`; HUD rysowany w Flame → `camera.viewport.add(...)`.
- Overlaye Fluttera: `GameWidget(game: …, overlayBuilderMap: {...})` + `game.overlays.add/remove`, sterowane przez `AppState` (R-019/R-020).
- Kamera: `CameraComponent.withFixedResolution(...)` lub `viewfinder.visibleGameSize` zamiast ręcznego skalowania. Jednostki świata w metrach; sprite dopasowany do rozmiaru bryły z configu (D-014).
- Cykl życia komponentu: `onLoad` (async, assety) → `onMount` → `update(dt)` / `render(canvas)` → `onRemove`. Konstruktor nie używa `game`.
- Dostęp do gry: mixin `HasGameReference<HotdogForgeGame>` (nie `findGame()`, nie singletony).
- DI: `AppBootstrap` → konstruktor gry → konstruktory komponentów. Bez service locatorów.

## 3. Assety i animacje
- `await images.loadAll([...])` w `onLoad` gry; w komponentach `game.images.fromCache(...)` → `SpriteComponent`.
- Animacje klatkowe: `SpriteAnimationComponent` + `SpriteAnimation.fromFrameData`. Iskry są proceduralne (smugi w `VfxLayer`, D-033/D-043), nie z arkusza.
- Cross-fade stanów parówki: kilka `SpriteComponent` z `opacity` (`HasPaint`) liczoną z `doneness` co klatkę — stan ciągły, nie efekt.
- Blend żaru: `paint.blendMode = BlendMode.plus` na `SpriteComponent`.

## 4. Fizyka (Forge2D)
- `BodyComponent` z `createBody()`; `BodyDef`/`FixtureDef` (damping, restitution, wymiary) z `GameConfig`.
- Tilt → `body.applyForce(Vector2(tilt * tiltForce, 0))` w `update`.
- Bandy rusztu = statyczne `BodyComponent`. Ruch tylko w X: `PrismaticJoint` albo zerowanie `vy` — decyzja w R-016.
- Lot do bułki: wyłączenie ciała z symulacji (`body.setType(BodyType.kinematic)` / `setActive(false)`) + `MoveEffect`.

## 5. Efekty, cząsteczki, kamera
- Tweeny = efekty Flame: `MoveEffect`, `ScaleEffect`, `OpacityEffect`, `RotateEffect`, `SequenceEffect` + `EffectController(duration:, curve:)`. Squash & stretch = `ScaleEffect` z `alternate: true`.
- Cząsteczki (R-037, D-043): jedna `ParticlePool` (tablice typowane, limit `juice.maxParticles`, bez alokacji w grze) + `VfxLayer` rysujący wsadowo (`drawRawAtlas` dla dymu/ognia/błysków, `drawVertices` dla iskier). Nie wracać do `ParticleSystemComponent` per emisja — na telefonie kosztowało 8–15 FPS.
- Screen shake: efekt na `camera.viewfinder` (`MoveEffect.by` z `NoiseEffectController` / `SineEffectController`).
- Hitstop: `timeScale` (mixin `HasTimeScale`) na `GrillWorld`, nie na grze (D-033) — `dt` podawane do `RunSession` jest wtedy też przeskalowane (świadomie: symulacja zamarza razem z obrazem).
- `TimerComponent` tylko dla wizualiów; reguły czasowe gry są w `core`.

## 6. Wejście
- Klawiatura: mixin `KeyboardEvents` na grze (lub `KeyboardHandler` na komponencie) → **`VirtualInputSink`** (R-012). Nigdy bezpośrednio na parówkę.
- Dotyk: przyciski w overlayu albo `TapCallbacks`/`DragCallbacks` → ten sam `VirtualInputSink`.
- BLE i żyroskop są poza Flame (`infrastructure`) — gra widzi tylko `InputLatch.take()`.

## 7. Debug, audio, testy
- Odczyt FPS + stan rundy: F3 (bez `debugMode`, nie zakłóca pomiaru); `debugMode = true` (hitboxy, współrzędne): F4 — mierzy się FPS tylko z wyłączonym F4.
- Audio: za portem `SfxPort`/`AudioOutput` (`lib/core/audio`); implementacja `FlameAudioOutput` — własny pierścień `AudioPlayer` na dźwięk (limit głosów, `AudioPool` go nie egzekwuje) + `MusicPlaylist`; dźwięki wyzwala `SfxCuer` z `GameEvent` i stanu (drip) — D-038.
- Testy warstwy gry są opcjonalne (D-014). Jeśli potrzebne: `flame_test` (`testWithGame`) — nowa dev-dependency wymaga zgody użytkownika.

## 8. Czego nie robić
- Flame/Forge2D/`Vector2`/`dart:ui` w `lib/core` i `lib/config` (hook blokuje). Pozycja parówki w `core` = znormalizowany `double`.
- Logika gry w `update` komponentu, stany jako pola `bool` zamiast sealed, ręczne tweeny/liczniki tam, gdzie jest efekt Flame.
