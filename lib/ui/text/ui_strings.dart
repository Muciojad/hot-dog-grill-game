import '../../core/input/ble_link_status.dart';
import '../../core/simulation/round_rules.dart';

/// A piece of a paragraph; `highlighted` ones use the accent colour.
typedef TextSegment = (String text, bool highlighted);

/// Every text shown by the UI; widgets only look strings up here.
abstract final class UiStrings {
  // Start menu.
  static const String titleTop = 'HOT-DOG';
  static const String titleBottom = 'GRILL RUSH';
  static const String subtitle = 'Przygotuj kiełbaski\ndo hot-dogów';
  static const List<TextSegment> howToSteer = [
    ('Steruj lewo-prawo ', false),
    ('tiltem', true),
    ('/', false),
    ('przyciskami', true),
    ('\nżeby poruszać kiełbaskę po ruszcie', false),
  ];
  static const List<TextSegment> howToPack = [
    ('Użyj gestu ', false),
    ('push', true),
    (' lub środkowego\nprzycisku, by wydać hot doga', false),
  ];
  static const String warning =
      'Nie spal kiełbaski ani nie podawaj\njej surowej!';
  static const String play = 'GRAJ';
  static const String loading = 'Ładowanie…';
  static const String loadFailed = 'Nie udało się wczytać gry';

  static String bleButton(BleLinkStatus status) => switch (status) {
    BleIdle() => 'PODŁĄCZ KONTROLER',
    BleConnecting() => 'ŁĄCZENIE…',
    BleConnected() => 'KONTROLER PODŁĄCZONY',
    BleDisconnected() => 'PODŁĄCZ PONOWNIE',
    BleFailed(reason: BleFailure.permissionDenied) => 'BRAK ZGODY · PONÓW',
    BleFailed(reason: BleFailure.notFound) => 'NIE ZNALEZIONO · PONÓW',
    BleFailed(reason: BleFailure.connectionFailed) => 'BŁĄD · PONÓW',
  };

  // Run summary.
  static const String hotDogsPacked = 'WYDANE HOT-DOGI';
  static const String playAgain = 'ZAGRAJ\nPONOWNIE';
  static const String newRecord = 'NOWY REKORD!';

  static String best(int best) => 'REKORD $best';

  static String failReason(FailReason reason) => switch (reason) {
    FailReason.burnt => 'SPALONA!',
    FailReason.undercooked => 'SUROWA!',
    FailReason.timeout => 'KONIEC CZASU!',
  };

  // HUD.
  static const String cookProgress = 'Wysmażenie';

  static String percent(int value) => '$value%';

  static String cookWindow(int minPercent, int maxPercent) =>
      '$minPercent% - $maxPercent%';

  // Accessibility labels.
  static const String tiltLeft = 'Tilt left';
  static const String tiltRight = 'Tilt right';
  static const String push = 'Push';

  static String sound({required bool on}) => on ? 'Sound on' : 'Sound off';
}
