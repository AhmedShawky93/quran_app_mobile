import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/wird_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('pages read fill today and the khatma', () async {
    final day = DateTime(2026, 12, 10, 9);
    var plan = await WirdPlanStorage.startPlan(pagesPerDay: 4, startPage: 1, now: day);
    expect(plan.pagesToday, 0);
    expect(plan.remainingPages, 604);

    plan = await WirdPlanStorage.recordPage(1, now: day);
    expect(plan.pagesToday, 1);
    plan = await WirdPlanStorage.recordPage(5, now: day);
    expect(plan.pagesToday, 5);
    expect(plan.metToday, isTrue);
    expect(plan.pagesRead, 5);
    expect(plan.remainingPages, 599);
    expect(plan.daysToFinish, 150);
    expect(plan.finishDate(day), DateTime(2027, 5, 9));
  });

  test('a new day starts a fresh count and keeps a met streak', () async {
    final day1 = DateTime(2026, 12, 10, 22);
    final day2 = DateTime(2026, 12, 11, 6);
    await WirdPlanStorage.startPlan(pagesPerDay: 2, startPage: 1, now: day1);
    await WirdPlanStorage.recordPage(3, now: day1);
    final plan = await WirdPlanStorage.recordPage(4, now: day2);

    expect(plan.pagesToday, 1);
    expect(plan.streakDays, 1);
    expect(plan.pagesRead, 4);
  });

  test('missing the target breaks the streak', () async {
    final day1 = DateTime(2026, 12, 10, 8);
    final day2 = DateTime(2026, 12, 11, 8);
    await WirdPlanStorage.startPlan(pagesPerDay: 5, startPage: 1, now: day1);
    await WirdPlanStorage.recordPage(2, now: day1);
    final plan = await WirdPlanStorage.recordPage(2, now: day2);

    expect(plan.pagesToday, 0);
    expect(plan.streakDays, 0);
  });

  test('the plan survives a reload', () async {
    final day = DateTime(2026, 12, 10, 9);
    await WirdPlanStorage.startPlan(pagesPerDay: 3, startPage: 100, now: day);
    await WirdPlanStorage.recordPage(103, now: day);

    final reloaded = await WirdPlanStorage.loadOrCreate(now: day);
    expect(reloaded.pagesPerDay, 3);
    expect(reloaded.startPage, 100);
    expect(reloaded.pagesRead, 4);
    expect(reloaded.totalPages, 505);
  });
}
