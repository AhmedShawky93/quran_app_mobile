/// Counts down a set number of minutes and stops the recitation when it runs
/// out, so a reader can fall asleep listening without the audio playing all
/// night.
class SleepTimer {
  final Duration duration;
  Duration _remaining;
  bool _running = false;

  SleepTimer({this.duration = const Duration(minutes: 30)}) : _remaining = duration;

  Duration get remaining => _remaining;

  bool get isRunning => _running;

  bool get isExpired => _remaining <= Duration.zero;

  /// Minutes left, rounded up, for the label on the button.
  int get minutesLeft {
    if (_remaining <= Duration.zero) return 0;
    return (_remaining.inSeconds / 60).ceil();
  }

  void start([Duration? newDuration]) {
    if (newDuration != null) {
      _remaining = newDuration;
    } else if (_remaining <= Duration.zero) {
      _remaining = duration;
    }
    _running = true;
  }

  void cancel() {
    _running = false;
    _remaining = duration;
  }

  /// One second of listening. Returns true on the tick that empties the timer.
  bool tick() {
    if (!_running || _remaining <= Duration.zero) return false;
    _remaining -= const Duration(seconds: 1);
    if (_remaining > Duration.zero) return false;
    _remaining = Duration.zero;
    _running = false;
    return true;
  }
}
