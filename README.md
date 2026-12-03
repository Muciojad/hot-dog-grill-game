# Hot-Dog Grill Rush

[![CI / Deploy](https://github.com/Muciojad/hot-dog-grill-game/actions/workflows/ci_deploy.yml/badge.svg?branch=master)](https://github.com/Muciojad/hot-dog-grill-game/actions/workflows/ci_deploy.yml)

**▶ Play in the browser: https://muciojad.github.io/hot-dog-grill-game/**

A top-down 2D arcade game built with **Flutter + Flame + Forge2D**. Roll a sausage across a grill whose heat drifts
and flares up, then punch it into a bun while it sits in the golden doneness window. Too early - raw. Too late - burnt.
Too slow - the order times out. One mistake ends the run; beat your best streak.

It is designed for a physical **BLE motion controller** (Żabka Triki protocol, or an M5Stack Atom Matrix running the
Triki-mimic firmware from this repo), with phone-gyro and keyboard/touch fallbacks.

![Gameplay](docs/media/gameplay.gif)

### Playing with the BLE controller
https://github.com/user-attachments/assets/4cb79a76-b42a-4ab5-9c7f-3623d077fa77

Desktop Chrome connected over Web Bluetooth to an M5Stack Atom Matrix running the Triki-mimic
firmware from `firmware/`. Tilting the controller left/right rolls the sausage across the grill,
a quick upward flick packs it into the bun, and the Atom's LEDs mirror the game state
(orange - cooking, green - golden window, red - danger).

## Highlights
- **Pure-Dart simulation core** - heat field, Flare-Ups, grease fires, doneness model, difficulty curve and app/round
  state machines (`sealed` classes) have no Flutter or Flame imports and are unit-tested in isolation (1000+ tests).
- **Data-driven** - every gameplay parameter lives in `assets/config/grill_config.json`. At startup the game fetches a
  live config from **RuntimeDeck** (JSON API), validates it, caches it, and falls back to the bundled asset on any error.
- **BLE controller over Web Bluetooth** - binary GATT protocol (Nordic UART Service, 14-byte IMU frames at ~100 Hz),
  parsed by a pure-Dart, fuzz-style tested decoder; tilt drives the physics body, an accelerometer impulse is the `Push`.
- **Custom firmware** - `firmware/` turns an M5Stack Atom Matrix into a Triki-compatible controller with LED feedback.
- **Mobile-web performance** - fragment shader for the coal bed with baked halo/noise, pooled and batched particles
  (`drawRawAtlas`), warm-up behind a loading screen; ~60 FPS on a mid-range phone.
- **CI/CD** - format → analyze → test on every push and PR; `master` builds the web release and deploys it to GitHub
  Pages.

## Architecture
```mermaid
flowchart TD
    main[main.dart] --> app
    app["app/<br/>composition root, constructor DI"] --> ui & game & infrastructure
    ui["ui/<br/>overlays + presenters (MVP)"] --> core & config
    game["game/<br/>Flame components, Forge2D world, VFX"] --> core & config
    infrastructure["infrastructure/<br/>BLE, sensors, HTTP, storage, audio"] --> core & config
    config["config/<br/>immutable GameConfig + validation"] --> core
    core["core/<br/>pure Dart: simulation, state machines, input contracts"]
```
- `core` and `config` are pure Dart. `game` and `ui` never import `infrastructure` - they see only the interfaces from
  `core` (e.g. `ControllerInputSource`). These boundaries are enforced by an edit hook (`.claude/hooks/`).
- The game loop drives the simulation; Flame components only render state and emit effects.
- Design notes and the decision log: [`PROJECT_SPEC.md`](PROJECT_SPEC.md), [`docs/DECISIONS.md`](docs/DECISIONS.md)
  (in Polish).

## How it was built with agentic approach

This was my first Flutter project. I come from 7 years of commercial Unity developer work experience. The game went from an empty repo to a deployed, playable build in about 2.5 days, with Claude Code as the main tool. The point was not to let the agent write everything. The point was to set up a workflow where I own the architecture and the agent's output is checked automatically and by me.

### Ground rules
- **Design before code.** Every bigger change starts in plan mode. Class structure, interfaces and edge cases are agreed in conversation before the first line is written.
- **Work chunks.** One module or logical step per iteration.
- **Tests are not negotiable.** The agent may not weaken assertions or thresholds to make a test pass. A failing test is treated as a bug in production code. Changing a test needs a written reason and my approval.
- **Data-driven tuning.** No gameplay values are hardcoded. They live in a validated `GameConfig` that can be overridden live from a remote config service.

### Knowledge base in the repo (`.claude/`, `docs/`)
Internal docs and skills are written in Polish
| Piece | What it does |
| :-- | :-- |
| `CLAUDE.md` + `STATUS.md` | Project rules and current state (next step, recent work, active pitfalls). Loaded every session, so a fresh context starts where the last one stopped. |
| `docs/ROADMAP.md` | 44 small tasks (`R-0NN`). Each has scope, acceptance criteria and pointers to the spec sections it needs. |
| `docs/DECISIONS.md` | 49 ADR-style entries: context, decision, consequences, gotchas. The agent reads only the entries tagged for the area it touches. |

### Skills (task lifecycle)
- **`/task-start`**: picks the task and loads only its roadmap entry and the spec/decision sections it references, which keeps the context small.
- **`chunk-review-and-tests`**: *Phase A* drafts purpose-driven "sketchy tests" and asks me about edge cases before implementation. *Phase B* reviews the diff against the standards and starts the review agents.
- **`flutter-architecture-standards`**: layer boundaries, DI, sealed state machines, MVP for overlays, naming and test conventions.
- **`/task-done`**: runs analysis and tests, records progress in STATUS/ROADMAP/DECISIONS, proposes a one-line commit and reminds me to `/clear`.

### Hooks (rules enforced by the harness, not by trust)
- **PostToolUse `post_edit_guard.dart`**: runs after every Dart edit and blocks layer violations. `lib/core` must be pure Dart (allowlisted imports, no Flutter/Flame), presenters cannot import widgets, and `game`/`ui` cannot import `infrastructure`. It also returns per-file analyzer errors right away.
- **Stop `stop_analyze_guard.dart`**: runs `dart analyze --fatal-infos` on changed files before the agent can finish its turn.
- **Permissions**: secrets (`env.json`) cannot be read or committed, and destructive git/file commands are denied.

### Parallel review agents
Two read-only subagents review each chunk in parallel:
- **`arch-reviewer`**: SOLID, layer boundaries, DI, state machines, config-driven values.
- **`test-and-bug-reviewer`**: weakened or tautological tests, missing edge cases, and runtime/mobile/BLE bugs that unit tests don't catch.

After that I review the change myself, playtest it on real hardware and fix small details by hand where that's faster.

### Context management
Sessions stay short and focused on one task. State is persisted to `STATUS.md` before every `/clear`. `CLAUDE.md` defines what must survive compaction (current task, agreed contracts, failing tests, open questions) and what to drop (build logs, dead ends). If two or three fix attempts fail, the agent stops, writes down what it learned and restarts with a clean context.

## Controls
| Input | Tilt (roll the sausage) | Push (pack into the bun) |
| :-- | :-- | :-- |
| BLE controller | tilt left / right | sharp punch / jab |
| Phone (no controller) | tilt the phone | sharp jab with the phone |
| Keyboard / touch | ← → or A / D, side buttons, or drag | Space or the middle button |

The in-game UI is in Polish. **GRAJ** (play) and **ZAGRAJ PONOWNIE** (retry) are tapped or confirmed with Enter - a
`Push` never starts or restarts a run.

## Connecting the controller (Chrome / Edge)
Web Bluetooth works in Chrome and Edge on desktop and Android, over HTTPS or `localhost` (the GitHub Pages build
qualifies). Safari and iOS browsers do not support it.
1. Power on the Triki or the Atom Matrix with the Triki-mimic firmware (its LED matrix breathes blue while advertising).
2. Open the game and click **PODŁĄCZ KONTROLER** (connect controller) in the start menu.
3. Pick a device whose name starts with `Triki` (the M5 shows up as `Triki-M5`) and confirm.
4. The button changes to **KONTROLER PODŁĄCZONY** (connected); the Atom's LEDs then follow the game (orange - cooking,
   green - in the golden window, red - danger).

If the button is missing, the browser has no `navigator.bluetooth`. If pairing fails, check `about:bluetooth-internals`.

## BLE protocol (Triki-compatible)
| Element | Value |
| :-- | :-- |
| Service (NUS) | `6e400001-b5a3-f393-e0a9-e50e24dcca9e` |
| RX - write | `6e400002-…` |
| TX - notify | `6e400003-…` |
| Start streaming | write `20 10 00 D0 07 68 00 03` to RX (again after every reconnect) |
| Frame (14 B) | `22 00` + `int16` LE gyroX, gyroY, gyroZ, accelX, accelY, accelZ |
| Scale | 131 LSB/(°/s), 2048 LSB/g; ~100 Hz |
| LED extension (Triki-M5 only) | write `F0 <state>`: 0 idle, 1 cooking, 2 sweet spot, 3 danger |

The protocol follows the community analysis
[zabka-triki-hardware](https://github.com/Piwencjusz/zabka-triki-hardware) and has not been verified on an original
Triki. Firmware build, axis calibration and a manual test checklist: [`firmware/README.md`](firmware/README.md).

## Running locally
Requires **Flutter 3.50.1** (stable).
```sh
flutter pub get
flutter run -d chrome                     # bundled config
flutter test                              # unit and widget tests
dart analyze --fatal-infos
```
Live config: copy `env.example.json` to `env.json` (git-ignored), fill in the three `RUNTIMEDECK_*` keys and run
`flutter run -d chrome --dart-define-from-file=env.json`. The console logs `Config loaded from live`. The live JSON must be
the full contract from `assets/config/grill_config.json` - a missing field rejects it and the game falls back to the
bundled config.

Append `?fps` to the URL to show an FPS counter.

## Deployment
`.github/workflows/ci_deploy.yml`:
- every push to `master` / `dev` and every pull request: format check, `dart analyze --fatal-infos`, `flutter test`;
- push to `master` (or a manual run on it): `flutter build web --release --base-href /<repo>/` with the RuntimeDeck keys
  from repository secrets, then deploy to GitHub Pages.

Keys passed with `--dart-define` end up in the web bundle, so the RuntimeDeck key is read-only and treated as public.
