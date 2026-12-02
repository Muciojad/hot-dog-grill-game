import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Reports user gestures (Web lets audio start only after one) and whether
/// the app is in the foreground, for everything under [child].
class AudioActivityScope extends StatefulWidget {
  const AudioActivityScope({
    required this.onUserGesture,
    required this.onActiveChanged,
    required this.child,
    super.key,
  });

  final VoidCallback onUserGesture;
  final void Function({required bool active}) onActiveChanged;
  final Widget child;

  @override
  State<AudioActivityScope> createState() => _AudioActivityScopeState();
}

class _AudioActivityScopeState extends State<AudioActivityScope> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => widget.onActiveChanged(active: true),
      onHide: () => widget.onActiveChanged(active: false),
    );
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _lifecycle.dispose();
    super.dispose();
  }

  // Never consumes the key — the game still gets it.
  bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent) widget.onUserGesture();
    return false;
  }

  @override
  Widget build(BuildContext context) => Listener(
    // A touch counts as activation on release, not on press.
    onPointerUp: (_) => widget.onUserGesture(),
    behavior: HitTestBehavior.translucent,
    child: widget.child,
  );
}
