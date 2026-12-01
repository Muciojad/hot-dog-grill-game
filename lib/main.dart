import 'package:material_ui/material_ui.dart';

/// Placeholder (R-002) — will eventually launch `AppBootstrap`.
void main() {
  runApp(const PlaceholderApp());
}

class PlaceholderApp extends StatelessWidget {
  const PlaceholderApp({super.key});

  static const String title = 'Hot-Dog Grill Rush';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: title,
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const Scaffold(
        body: Center(child: Text(title, style: TextStyle(fontSize: 32))),
      ),
    );
  }
}
