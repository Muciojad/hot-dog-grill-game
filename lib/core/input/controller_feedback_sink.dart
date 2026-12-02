import 'controller_input_source.dart';
import 'input_source_selector.dart';

/// Where controller feedback goes: the input the player is using now.
abstract interface class ControllerFeedbackSink {
  InputKind get activeInput;

  Future<void> sendFeedback(ControllerFeedbackState state);
}
