import 'package:daily_sip/main.dart';
import 'package:daily_sip/water_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime now;
  late SharedPreferences prefs;

  setUp(() async {
    now = DateTime(2026, 12, 31, 12);
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  WaterLog newLog() => WaterLog(prefs, now: () => now);

  double ring(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((p) => p.painter)
      .whereType<RingPainter>()
      .single
      .progress;

  Future<void> tapAdd(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.text('Add a glass'));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('ring fills with each glass and stays full past the goal', (
    tester,
  ) async {
    await tester.pumpWidget(DailySipApp(log: newLog()));
    expect(ring(tester), 0);

    await tapAdd(tester, 1);
    expect(ring(tester), 1 / 8);
    expect(find.text('7 glasses to go'), findsOneWidget);

    await tapAdd(tester, 7);
    expect(ring(tester), 1);
    expect(find.text('Goal reached. Nice work!'), findsOneWidget);

    await tapAdd(tester, 1);
    expect(ring(tester), 1);
    expect(find.text('9'), findsOneWidget);
  });

  test('count survives a restart on the same day', () {
    newLog().addGlass();
    newLog().addGlass();
    expect(newLog().today, 2);
  });

  test('count is zero the next day', () {
    newLog().addGlass();
    now = DateTime(2027, 1, 1);
    expect(newLog().today, 0);
    expect(newLog().addGlass(), 1);
  });

  testWidgets('resets at midnight while open', (tester) async {
    now = DateTime(2026, 12, 31, 23, 59);
    await tester.pumpWidget(DailySipApp(log: newLog()));
    await tapAdd(tester, 3);

    now = DateTime(2027, 1, 1);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);
    expect(ring(tester), 0);
  });

  testWidgets('resets when reopened on a new day', (tester) async {
    await tester.pumpWidget(DailySipApp(log: newLog()));
    await tapAdd(tester, 3);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    now = DateTime(2027, 1, 1, 8);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);
  });
}
