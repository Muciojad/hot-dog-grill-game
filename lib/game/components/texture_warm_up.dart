import 'dart:async';
import 'dart:ui';

import 'package:flame/components.dart';

/// Draws every one of [_images] tiny and barely visible for [_frames]
/// rendered frames, then removes itself: the textures reach the GPU behind
/// the loading screen, not at their first use in a run (the burnt sausage).
final class TextureWarmUpComponent extends Component {
  TextureWarmUpComponent(this._images, {required int frames})
    : _framesLeft = frames;

  final List<Image> _images;
  int _framesLeft;
  final Completer<void> _done = Completer<void>();
  final Paint _paint = Paint()..color = const Color(0x01FFFFFF);
  static const Rect _target = Rect.fromLTWH(0, 0, 0.01, 0.01);

  /// Completes after the last warm-up frame, or when removed early.
  Future<void> get done => _done.future;

  @override
  void render(Canvas canvas) {
    if (_framesLeft <= 0) return;
    for (final image in _images) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        _target,
        _paint,
      );
    }
    if (--_framesLeft == 0) {
      _complete();
      removeFromParent();
    }
  }

  void _complete() {
    if (!_done.isCompleted) _done.complete();
  }

  @override
  void onRemove() {
    _complete();
    super.onRemove();
  }
}
