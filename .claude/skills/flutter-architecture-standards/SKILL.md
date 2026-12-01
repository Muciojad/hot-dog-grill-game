---
name: flutter-architecture-standards
description: Use when writing, refactoring, or designing any Dart/Flutter/Flame code in this repository. Enforces SOLID, clean code, naming conventions, DI, sealed State Machines, idiomatic MVP, data-driven config, and purposeful unit tests.
---

# Standardy Techniczne — Flutter / Flame / Forge2D

## 1. Granice warstw (twardy podział)
- **`lib/core/` oraz `lib/config/`:** 100% czysty Dart. Dozwolone importy (biała lista egzekwowana hookiem): `dart:async|collection|convert|core|math|typed_data`, pakiety `meta`, `collection` oraz pliki z `lib/core` i `lib/config`. W szczególności **zakaz** `package:flutter/*`, `package:flame*`, `package:forge2d/*`, `dart:ui`, `dart:io` i pakietów infrastruktury. Cała logika symulacji, fizyki domenowej, trudności, parsera BLE i Anti-Cheat żyje tutaj.
- **`lib/infrastructure/`:** konkretne implementacje interfejsów (BLE `universal_ble`, HTTP RuntimeDeck, lokalny zapis).
- **`lib/game/`:** cienka warstwa prezentacji i Forge2D (`BodyComponent`, sprite'y, cząsteczki, VFX). Komponenty Flame NIE podejmują decyzji biznesowych — delegują je do modeli w `lib/core/`.
- **`lib/ui/`:** idiomatyczne MVP dla Fluttera (Overlays).
- **`lib/app/`:** jedyne miejsce, które zna `lib/infrastructure/` — `lib/game` i `lib/ui` zależą wyłącznie od interfejsów.

## 2. SOLID, SRP i rozmiar klas
- Jedna klasa = jedna odpowiedzialność (SRP). **Zakaz God Objects i monolitów** — celuj w małe, kompaktowe klasy (< 150–200 linii) i krótkie metody (< 30 linii).
- Zależności zewnętrzne (`ControllerInputSource`, `GameConfigRepository`, `ScoreRepository`) zawsze za `abstract interface class`.
- **Dependency Injection:** czyste Constructor Injection spinane w jednym miejscu (`lib/app/app_bootstrap.dart`). Zakaz ukrytych singletonów i globalnego stanu mutowalnego.

## 3. Wzorce w projekcie
- **State Machine:** zawsze na `sealed class` Darta 3 + wyczerpujący `switch`. Zakaz zarządzania stanem gry przez zestaw luźnych flag boolowskich (`isPlaying && !isDead && !isSpawning`).
- **Idiomatyczne MVP (UI):**
  - `Presenter` w `lib/ui/presenters/` NIE importuje `material.dart` ani `widgets.dart`. Wystawia niemutowalny `UiState` (np. `ValueNotifier<T>`) i przyjmuje intencje użytkownika (`onPlayTapped()`, `onRetryTapped()`).
  - `Overlay` (View) w `lib/ui/overlays/` jest maksymalnie głupi — tylko renderuje `UiState` i przekazuje zdarzenia do Presentera.
- **Data-driven:** zero magicznych liczb w logice. Wszystkie parametry gry, balansu, fizyki i Anti-Cheat pochodzą z niemutowalnego `GameConfig` ładowanego z JSON.

## 3a. Flame / Forge2D (D-019)
- Kod w `lib/game` pisz według `docs/FLAME_GUIDELINES.md` (przeczytaj przed pierwszą zmianą w tej warstwie).
- Jedno miejsce tykania symulacji: `HotdogForgeGame.update(dt)` (clamp `dt` → `InputLatch.take()` → `RunSession.tick` → rozesłanie `GameEvent` → `super.update`). Zero `Timer.periodic`/`Ticker`/`Future.delayed` do logiki gry.
- Tweeny, cząsteczki, shake, hitstop, overlaye, klawiatura, audio = gotowe API Flame (efekty, `ParticleSystemComponent`, `camera.viewfinder`, `HasTimeScale`, `overlayBuilderMap`, `KeyboardEvents` → `VirtualInputSink`, `AudioPool`) — nie piszemy własnych odpowiedników.
- Komponenty tylko czytają stan `core` / reagują na `GameEvent`; reguły gry nigdy w `update` komponentu ani w `TimerComponent`.

## 4. Konwencje nazw i styl Darta
- Pliki i katalogi: `snake_case.dart`.
- Klasy, enumy, typedefy: `UpperCamelCase`.
- Zmienne, metody, parametry: `lowerCamelCase`.
- Prywatne pola: `_leadingUnderscore`.
- Komentarze (`//`, `///`) oraz opisy `test(...)`/`group(...)`/`reason:` — **wyłącznie po angielsku**, w `lib/` i `test/`. Komentuj tylko to, czego kod sam nie mówi (dlaczego, nie co).
- Preferuj `final`, `const` i niemutowalne modele danych (z metodą `copyWith` tam gdzie potrzebna).
- Zawsze zwalniaj zasoby (`StreamSubscription.cancel()`, `ValueNotifier.dispose()`, rozłączenie BLE) oraz clampuj `dt` w pętli gry (np. `dt.clamp(0.0, 0.05)`), by uniknąć skoków po wybudzeniu aplikacji.

## 5. Wymóg testowalności i integralności testów
- Każda klasa **z logiką** w `lib/core/` i `lib/config/` musi mieć odpowiadający plik testów w `test/` (same interfejsy i proste modele bez logiki — nie).
- **Determinizm:** symulacja (`HeatField`, Flare-Upy, `DifficultyCurve`) i Anti-Cheat nie wołają `DateTime.now()` ani `Random()` bez ziarna — czas (`dt`, timestampy) i `Random(seed)` są wstrzykiwane, żeby testy były powtarzalne.
- Pisz testy **z konkretnym celem** (inwarianty, warunki brzegowe, przypadki porażki i manipulacji Anti-Cheat), nigdy tautologie kopiujące wzór z implementacji ani testy weryfikujące wyłącznie wywołania mocków.
- **Zakaz dopasowywania asercji do wadliwego kodu.** Testy modyfikujemy wyłącznie wtedy, gdy sam test był błędnie zaprojektowany — po wyraźnej akceptacji użytkownika.