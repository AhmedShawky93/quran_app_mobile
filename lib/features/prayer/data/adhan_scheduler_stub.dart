/// One prayer entry the scheduler needs: its Arabic name and its local time.
typedef PrayerSlot = ({String name, DateTime time});

/// No-op scheduler used where local notifications are not available (web).
///
/// Every method succeeds quietly so the prayer screen never has to branch on
/// the platform; [isSupported] tells the UI whether the switch does anything.
class AdhanScheduler {
  bool get isSupported => false;

  Future<bool> ensurePermission() async => false;

  Future<bool> ensureExactAlarms() async => false;

  Future<void> schedule({
    required List<PrayerSlot> prayers,
    required String city,
    bool askForExact = true,
  }) async {}

  Future<void> showTest() async {}

  Future<void> cancel() async {}
}

AdhanScheduler createAdhanScheduler() => AdhanScheduler();
