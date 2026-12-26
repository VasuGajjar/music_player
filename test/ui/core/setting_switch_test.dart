import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/ui/core/theme/app_theme.dart';
import 'package:music_player/ui/core/widgets/setting_switch.dart';

void main() {
  Future<List<bool>> pump(WidgetTester tester) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SettingSwitch(
            title: 'Offline mode',
            subtitle: "Only play what's saved on this phone",
            value: false,
            onChanged: changes.add,
          ),
        ),
      ),
    );
    return changes;
  }

  testWidgets('tapping anywhere on the row flips the switch', (tester) async {
    final changes = await pump(tester);

    await tester.tap(find.text('Offline mode'));
    expect(changes, [true]);

    await tester.tap(find.byType(Switch));
    expect(changes, [true, true]);
  });

  testWidgets('a screen reader meets one switch with its name', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    expect(
      tester.getSemantics(find.byType(SettingSwitch)),
      isSemantics(
        label: "Offline mode\nOnly play what's saved on this phone",
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });
}
