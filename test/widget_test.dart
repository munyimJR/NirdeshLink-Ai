import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nirdeshlink/data/catalogue.dart';
import 'package:nirdeshlink/data/session.dart';
import 'package:nirdeshlink/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final width in [390.0, 1440.0]) {
    testWidgets('Guest onboarding, search and save at $width', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width, 980);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final app = (await t.runAsync(
        () => Session.load(NavigatorApi('', http.Client())),
      ))!;
      await t.pumpWidget(NirdeshApp(app));
      await t.pumpAndSettle();
      expect(find.text('অতিথি হিসেবে শুরু করুন'), findsOneWidget);
      await t.tap(find.text('English'));
      await t.pumpAndSettle();
      await t.tap(find.text('Continue as guest'));
      await t.pumpAndSettle();
      await t.tap(find.text('Browse services'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'jonmo');
      await t.pumpAndSettle();
      expect(find.text('Birth registration'), findsOneWidget);
      await t.tap(find.text('Birth registration'));
      await t.pumpAndSettle();
      if (width < 720) {
        await t.drag(find.byType(ListView).last, const Offset(0, -600));
        await t.pumpAndSettle();
      }
      await t.ensureVisible(find.text('Save guide'));
      await t.pumpAndSettle();
      await t.tap(find.text('Save guide'));
      await t.pumpAndSettle();
      expect(app.saved, contains('birth'));
      await t.tap(find.text('Saved').first);
      await t.pumpAndSettle();
      expect(find.text('Birth registration'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  test('Catalogue matches aliases in all three scripts', () {
    const s = Service({
      'slug': 'birth',
      'bn': 'জন্ম নিবন্ধন',
      'en': 'Birth registration',
      'aliases': 'jonmo nibondhon',
    });
    for (final q in ['জন্ম', 'birth', 'jonmo']) {
      expect(s.matches(q), true);
    }
    expect(s.matches('passport'), false);
  });
}
