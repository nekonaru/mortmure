// App-level tests: save persistence and the splash to map flow.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mortmure/main.dart';
import 'package:mortmure/meta/profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('profile survives a save and load round trip', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    p.coins = 1234;
    p.level = 7;
    p.wallTrack = 3;
    p.skin = 0;
    p.save();

    final again = Profile();
    await again.load();
    expect(again.coins, 1234);
    expect(again.level, 7);
    expect(again.wallTrack, 3);
  });

  test('a broken save falls back to defaults', () async {
    SharedPreferences.setMockInitialValues({'mortmure_save_v1': 'not json'});
    final p = Profile();
    await p.load();
    expect(p.level, 1);
    expect(p.coins, 0);
  });

  test('a half-broken save applies nothing instead of half of it', () async {
    // coins parses fine, ownedSkins is corrupt: nothing may be applied.
    SharedPreferences.setMockInitialValues({
      'mortmure_save_v1': '{"schema":1,"coins":9999,"level":7,"ownedSkins":["x"]}',
    });
    final p = Profile();
    await p.load();
    expect(p.coins, 0);
    expect(p.level, 1);
  });

  test('saves carry a schema version', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    expect(p.toJson()['schema'], Profile.schemaVersion);
  });

  testWidgets('splash leads to the map screen', (tester) async {
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    expect(find.text('MORTMURE'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsOneWidget);
  });

  testWidgets('first launch shows the intro, then the map', (tester) async {
    final p = Profile();
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('THE WALL IS ALL THAT IS LEFT'), findsOneWidget);
    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('SLIDE TO AIM'), findsOneWidget);
    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HOLD THE WALL'));
    await tester.pumpAndSettle();
    expect(find.text('PLAY'), findsOneWidget);
    expect(p.introSeen, isTrue);
  });

  testWidgets('battle screen runs without exceptions', (tester) async {
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PLAY'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(CustomPaint), findsWidgets);
    // Dispose the battle screen (its ticker would otherwise keep running).
    await tester.pumpWidget(const SizedBox());
  });
}
