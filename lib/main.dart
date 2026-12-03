import 'dart:async';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_bootstrap.dart';
import 'app/app_env.dart';
import 'app/game_frame.dart';
import 'app/game_screen.dart';
import 'app/ui_warm_up.dart';
import 'ui/overlays/loading_overlay.dart';
import 'ui/presenters/loading_presenter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HotdogApp(env: AppEnv.fromEnvironment()));
}

/// Shows the loading screen at once, builds the app behind it and lifts it
/// only when the game is ready and warmed up (R-040).
class HotdogApp extends StatefulWidget {
  const HotdogApp({required this.env, super.key});

  static const String title = 'Hot-Dog Grill Rush';

  final AppEnv env;

  @override
  State<HotdogApp> createState() => _HotdogAppState();
}

class _HotdogAppState extends State<HotdogApp> {
  // Focused only once the loading screen is gone, so Enter cannot press
  // PLAY under it.
  final FocusNode _gameFocus = FocusNode(debugLabel: 'game');
  final LoadingPresenter _loading = LoadingPresenter();
  final Completer<void> _uiWarmedUp = Completer<void>();
  AppBootstrap? _app;
  bool _covered = true;

  @override
  void initState() {
    super.initState();
    _gameFocus.addListener(_onGameFocusChange);
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final app = await AppBootstrap.create(
        widget.env,
        onStep: _loading.stepDone,
      );
      if (!mounted) {
        await app.dispose();
        return;
      }
      setState(() => _app = app);
      await Future.wait([
        _step(LoadStep.uiImages, _precacheUi()),
        _step(LoadStep.game, app.game.loaded),
        _step(LoadStep.gameWarmUp, app.game.warmedUp),
        _step(LoadStep.uiWarmUp, _uiWarmedUp.future),
      ]);
    } on Object catch (error, stack) {
      debugPrint('Loading failed: $error\n$stack');
      if (mounted) _loading.failed(error);
    }
  }

  Future<void> _step(LoadStep step, Future<void> work) async {
    await work;
    _loading.stepDone(step);
  }

  Future<void> _precacheUi() => Future.wait([
    for (final path in GameScreen.uiImages)
      precacheImage(AssetImage(path), context),
  ]);

  void _onUiWarmedUp() => setState(_uiWarmedUp.complete);

  void _uncover() {
    setState(() => _covered = false);
    // After the rebuild: until then the screen still excludes focus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _gameFocus.requestFocus();
    });
  }

  void _onGameFocusChange() {
    final game = _app?.game;
    if (game == null) return;
    _gameFocus.hasFocus ? game.onFocusGained() : game.onFocusLost();
  }

  @override
  void dispose() {
    _gameFocus
      ..removeListener(_onGameFocusChange)
      ..dispose();
    _app?.dispose();
    _loading.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;
    return MaterialApp(
      title: HotdogApp.title,
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      color: GameFrame.background,
      home: DefaultTextStyle(
        style: GameScreen.textStyle,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GameFrame(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (app != null)
                    ExcludeFocus(
                      key: const ValueKey('screen'),
                      excluding: _covered,
                      child: _screen(app),
                    ),
                  if (app != null && !_uiWarmedUp.isCompleted)
                    UiWarmUp(
                      key: const ValueKey('uiWarmUp'),
                      onDone: _onUiWarmedUp,
                    ),
                ],
              ),
            ),
            // Covers the whole window, outside the frame's clip, so the title
            // glow fades into the letterbox instead of being cut at its edge.
            if (_covered)
              ValueListenableBuilder<LoadingUiState>(
                valueListenable: _loading.state,
                builder: (context, state, _) => LoadingOverlay(
                  state: state,
                  contentAspectRatio: GameFrame.aspectRatio,
                  onFaded: _uncover,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _screen(AppBootstrap app) => GameScreen(
    gameView: GameWidget(
      game: app.game,
      focusNode: _gameFocus,
      autofocus: false,
    ),
    touchInput: app.touchInput,
    bindings: app.screenBindings,
    debugReadout: app.game.debugReadout,
  );
}
