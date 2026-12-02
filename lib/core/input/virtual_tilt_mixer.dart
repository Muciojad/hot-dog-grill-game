import 'virtual_input_sink.dart';

/// Lets several controls (keyboard, on-screen buttons) drive one virtual
/// controller without stepping on each other: the tilt target is the clamped
/// sum of every channel, so releasing one control keeps another one's hold.
/// Push goes straight through.
final class VirtualTiltMixer {
  VirtualTiltMixer(this._output);

  final VirtualInputSink _output;
  final List<_Channel> _channels = [];

  /// A new independent control feeding this mixer.
  VirtualInputSink channel() {
    final channel = _Channel(this);
    _channels.add(channel);
    return channel;
  }

  void _sync() {
    var sum = 0.0;
    var anyHeld = false;
    for (final channel in _channels) {
      sum += channel.target;
      anyHeld |= channel.held;
    }
    if (!anyHeld) {
      _output.releaseTilt();
      return;
    }
    _output.setTiltTarget(sum.clamp(-1.0, 1.0));
  }
}

final class _Channel implements VirtualInputSink {
  _Channel(this._mixer);

  final VirtualTiltMixer _mixer;
  double target = 0;
  bool held = false;

  @override
  void setTiltTarget(double target) {
    this.target = target.isFinite ? target.clamp(-1.0, 1.0) : 0;
    held = true;
    _mixer._sync();
  }

  @override
  void releaseTilt() {
    target = 0;
    held = false;
    _mixer._sync();
  }

  @override
  void pressPush() => _mixer._output.pressPush();
}
