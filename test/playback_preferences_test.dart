import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/playback_preferences_store.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/sleep_timer.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('speed and repeat are remembered across a restart', () async {
    final store = PlaybackPreferencesStore.instance;
    addTearDown(store.debugReset);
    await store.ensureLoaded();
    expect(store.speed, 1.0);
    expect(store.repeat, isFalse);

    await store.setSpeed(1.25);
    await store.setRepeat(true);

    await store.debugReset();
    await store.ensureLoaded();
    expect(store.speed, 1.25);
    expect(store.repeat, isTrue);
  });

  test('a speed the app does not offer is ignored', () async {
    SharedPreferences.setMockInitialValues({'playback_speed_v1': 3.0});
    final store = PlaybackPreferencesStore.instance;
    addTearDown(store.debugReset);
    await store.ensureLoaded();
    expect(store.speed, 1.0);

    await store.setSpeed(9.0);
    expect(store.speed, 1.0);
  });

  test('the sleep timer counts down and reports when it runs out', () {
    final timer = SleepTimer(duration: const Duration(minutes: 1));
    expect(timer.isRunning, isFalse);
    expect(timer.minutesLeft, 1);

    // Nothing happens before it is started.
    expect(timer.tick(), isFalse);
    expect(timer.remaining, const Duration(minutes: 1));

    timer.start();
    expect(timer.isRunning, isTrue);
    for (var i = 0; i < 59; i++) {
      expect(timer.tick(), isFalse);
    }
    expect(timer.minutesLeft, 1);
    expect(timer.tick(), isTrue);
    expect(timer.remaining, Duration.zero);
    expect(timer.isRunning, isFalse);
    expect(timer.minutesLeft, 0);
  });

  test('cancelling resets the timer to its full length', () {
    final timer = SleepTimer(duration: const Duration(minutes: 30));
    timer.start(const Duration(minutes: 15));
    timer.tick();
    timer.cancel();
    expect(timer.isRunning, isFalse);
    expect(timer.remaining, const Duration(minutes: 30));
    expect(timer.minutesLeft, 30);
  });
}
