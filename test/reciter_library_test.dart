import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/favourite_reciter_store.dart';
import 'package:quran_app_mobile/features/quran/data/models/reciter_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('the library has twelve reciters, each with a working address', () {
    const reciters = ReciterModel.defaultReciters;
    expect(reciters.length, 12);
    expect(reciters.map((r) => r.id).toSet().length, 12);
    for (final reciter in reciters) {
      expect(reciter.identifier, isNotEmpty, reason: reciter.name);
      expect(reciter.bio, isNotEmpty, reason: reciter.name);
      final url = reciter.getAudioUrl(1);
      expect(
        url,
        'https://cdn.islamic.network/quran/audio/${reciter.bitrate}/${reciter.identifier}/1.mp3',
      );
    }
  });

  test('a favourite reciter is remembered and can be cleared', () async {
    final store = FavouriteReciterStore.instance;
    addTearDown(store.debugReset);
    await store.ensureLoaded();

    expect(store.reciter, isNull);
    await store.setFavourite(9);
    expect(store.isFavourite(9), isTrue);
    expect(store.reciter?.name, 'أبو بكر الشاطري');

    // A fresh start reads the same choice back.
    await store.debugReset();
    await store.ensureLoaded();
    expect(store.reciter?.id, 9);

    await store.clear();
    expect(store.reciter, isNull);
    await store.debugReset();
    await store.ensureLoaded();
    expect(store.reciter, isNull);
  });

  test('an unknown saved id falls back to no favourite', () async {
    SharedPreferences.setMockInitialValues({'favourite_reciter_v1': 999});
    final store = FavouriteReciterStore.instance;
    addTearDown(store.debugReset);
    await store.ensureLoaded();
    expect(store.reciterId, 999);
    expect(store.reciter, isNull);
  });
}
