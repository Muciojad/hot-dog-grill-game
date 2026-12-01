/// Intencje wirtualnego kontrolera (klawiatura, przeciąganie, przycisk
/// „PACK!”). UI i `KeyboardEvents` gry znają wyłącznie ten interfejs.
abstract interface class VirtualInputSink {
  /// Docelowy tilt w `[-1, 1]`; wartości spoza zakresu są obcinane,
  /// NaN/±Inf traktowane jak 0. Bieżący tilt dochodzi do celu płynnie.
  void setTiltTarget(double target);

  /// Puszczenie sterowania — tilt płynnie wraca do 0.
  void releaseTilt();

  /// Jednorazowy impuls Push (Spacja / „PACK!”).
  void pressPush();
}

/// Źródło bez własnego zegara: ramki powstają, gdy pętla gry przesuwa czas
/// (`HotdogForgeGame.update(dt)`, D-019) — zero timerów w warstwie wejścia.
abstract interface class FrameDrivenInput {
  /// Przesuwa czas o [dtSec] sekund i emituje jedną ramkę; `dtSec ≤ 0`
  /// lub nieskończone/NaN — bez zmian stanu i bez ramki.
  void advance(double dtSec);
}
