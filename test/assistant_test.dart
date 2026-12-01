import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nirdeshlink/data/catalogue.dart';
import 'package:nirdeshlink/data/session.dart';
import 'package:nirdeshlink/main.dart';
import 'package:nirdeshlink/ui/voice.dart';

http.Response reply(Object data) =>
    http.Response.bytes(utf8.encode(jsonEncode({'data': data})), 200);

Future<Session> open(WidgetTester t, NavigatorApi api) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(390, 2400);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({'onboarded': true, 'language': 'en'});
  final app = (await t.runAsync(() => Session.load(api)))!;
  await t.pumpWidget(NirdeshApp(app));
  await t.pumpAndSettle();
  return app;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('An answer without evidence links the official portal', (
    t,
  ) async {
    final api = NavigatorApi(
      'http://test',
      MockClient(
        (_) async => reply({
          'status': 'insufficient',
          'service': 'passport',
          'text': 'Not enough reviewed evidence.',
          'sources': [],
        }),
      ),
    );
    final app = await open(t, api);
    await t.tap(find.text('Nirdesh AI').last);
    await t.pumpAndSettle();
    expect(
      find.text('AI guidance is not an official decision.'),
      findsOneWidget,
    );
    await t.enterText(find.byType(TextField), 'passport fee');
    await t.pump();
    await t.tap(find.text('Send'));
    await t.pumpAndSettle();
    expect(find.text('Official portal'), findsOneWidget);
    await t.tap(find.text('Clear conversation'));
    await t.pumpAndSettle();
    expect(app.conversations, isEmpty);
    expect(find.text('Official portal'), findsNothing);
  });

  testWidgets('A failed question is kept for retry', (t) async {
    final app = await open(t, NavigatorApi('', http.Client()));
    await t.tap(find.text('Nirdesh AI').last);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'passport fee');
    await t.pump();
    await t.tap(find.text('Send'));
    await t.pumpAndSettle();
    expect(find.text('Service unavailable. Please try again.'), findsOneWidget);
    expect(find.text('passport fee'), findsOneWidget);
    expect(app.conversations[''], isEmpty);
  });

  testWidgets('Offline home explains and meets tap target guidance', (t) async {
    final app = await open(t, NavigatorApi('', http.Client()));
    await t.runAsync(app.refresh);
    await t.pumpAndSettle();
    expect(
      find.textContaining('Live information is unavailable'),
      findsOneWidget,
    );
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('The screenshot guide moves through its steps', (t) async {
    await open(t, NavigatorApi('', http.Client()));
    await t.tap(find.text('Services').last);
    await t.pumpAndSettle();
    await t.tap(find.text('National Identity Card'));
    await t.pumpAndSettle();
    await t.tap(find.text('Open an online account (you already have an NID)'));
    await t.pumpAndSettle();
    expect(find.text('Step 1 / 2'), findsOneWidget);
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text('Step 2 / 2'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('Every screenshot used by a guide is bundled', () {
    final guides =
        jsonDecode(File('assets/walkthroughs.json').readAsStringSync()) as List;
    for (final guide in guides) {
      for (final step in guide['steps']) {
        expect(
          File('assets/steps/${step['image']}.jpg').existsSync(),
          isTrue,
          reason: step['image'],
        );
        expect(step['en'], isNotEmpty);
        expect(step['bn'], isNotEmpty);
      }
    }
  });

  test('Spoken text omits citation markers', () {
    expect(
      spokenText('Open the portal. [1]\nSelect. [12]'),
      'Open the portal.\nSelect.',
    );
  });

  test('Bangla and English define the same strings', () {
    Set<String> keys(String lang) =>
        (jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map)
            .keys
            .cast<String>()
            .toSet();
    expect(keys('bn'), keys('en'));
  });
}
