import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_bootstrap.dart';
import 'app/app_env.dart';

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
  @override
  void dispose() {
    widget.app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: HotdogApp.title,
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: GameWidget(game: widget.app.game),
    );
  }
}
