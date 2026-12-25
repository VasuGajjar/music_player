import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

Finder _switch(String title) => find.descendant(
  of: find.ancestor(of: find.text(title), matching: find.byType(Row)).first,
  matching: find.byType(Switch),
);

void main() {
  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('signing in is optional and reversible', (tester) async {
    final app = await pumpApp(tester);
    await open(tester);
    expect(find.text("You're using a guest profile"), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text("You're signed in"), findsOneWidget);
    expect(app.session.current.signedIn, isTrue);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(app.session.current.signedIn, isFalse);
  });

  testWidgets('offers no sign-in where there are no accounts', (tester) async {
    await pumpApp(tester, canSignIn: false);
    await open(tester);

    expect(find.text('Sign in'), findsNothing);
    expect(find.textContaining('guest profile'), findsNothing);
    expect(find.text('Offline mode'), findsOneWidget);
  });

  testWidgets('shows the licence and where the source is', (tester) async {
    await pumpApp(tester, canSignIn: false);
    await open(tester);
    await tester.tap(find.text('Licences'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('GNU General Public License, version 3'),
      findsOneWidget,
    );
    expect(find.textContaining('Source code:'), findsOneWidget);
  });

  testWidgets('offline mode takes effect behind the sheet', (tester) async {
    await pumpApp(tester);
    await open(tester);
    await tester.tap(_switch('Offline mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text("You're offline"), findsOneWidget);
  });

  testWidgets('Wi-Fi only is remembered', (tester) async {
    final app = await pumpApp(tester);
    await open(tester);
    await tester.tap(_switch('Save on Wi-Fi only'));
    await tester.pumpAndSettle();

    expect(app.settings.current.wifiOnly, isFalse);
  });

  testWidgets('Manage opens saved songs', (tester) async {
    await pumpApp(tester);
    await open(tester);
    expect(find.text('28 MB on this phone'), findsOneWidget);
    await tester.tap(find.text('Manage'));
    await tester.pumpAndSettle();

    expect(find.text('4 songs ready offline'), findsOneWidget);
    expect(find.text('Offline mode'), findsNothing);
  });

  testWidgets('fits a small phone with text at 200%', (tester) async {
    await pumpApp(tester, size: smallPhone, textScale: 2);
    await open(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('rows are spaced and aligned as designed', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    final offline = tester.getRect(find.text('Offline mode'));
    final wifi = tester.getRect(find.text('Save on Wi-Fi only'));
    expect(wifi.top - offline.top, closeTo(56, 1));

    // Within the 2 that a 48 touch target adds around a 44 button.
    final edge = closeTo(designSize.width - 20, 2);
    expect(tester.getRect(find.text('Done')).right, edge);
    expect(tester.getRect(find.text('Manage')).right, edge);
  });
}
