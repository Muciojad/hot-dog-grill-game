import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_bootstrap.dart';
import 'app/app_env.dart';
import 'app/game_frame.dart';
import 'app/game_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = await AppBootstrap.create(const AppEnv.fromEnvironment());
  runApp(HotdogApp(app));
}

class HotdogApp extends StatefulWidget {
  const HotdogApp(this.app, {super.key});

  static const String title = 'Hot-Dog Grill Rush';

  final AppBootstrap app;

  @override
  State<HotdogApp> createState() => _HotdogAppState();
}

class _HotdogAppState extends State<HotdogApp> {
  final FocusNode _gameFocus = FocusNode(debugLabel: 'game');

  @override
  void initState() {
    super.initState();
    _gameFocus.addListener(_onGameFocusChange);
  }

  void _onGameFocusChange() {
    final game = widget.app.game;
    _gameFocus.hasFocus ? game.onFocusGained() : game.onFocusLost();
  }

  @override
  void dispose() {
    _gameFocus
      ..removeListener(_onGameFocusChange)
      ..dispose();
    widget.app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: HotdogApp.title,
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      color: GameFrame.background,
      home: GameFrame(
        child: GameScreen(
          gameView: GameWidget(game: widget.app.game, focusNode: _gameFocus),
          touchInput: widget.app.touchInput,
          bindings: widget.app.screenBindings,
          debugReadout: widget.app.game.debugReadout,
        ),
      ),
    );
  }
}
