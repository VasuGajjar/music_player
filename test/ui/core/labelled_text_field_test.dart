import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/ui/core/theme/app_theme.dart';
import 'package:music_player/ui/core/widgets/labelled_text_field.dart';

void main() {
  testWidgets('the field is 52 tall with its text 14 in, as designed', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: LabelledTextField(
            label: 'Name',
            hint: 'Friday night',
            controller: controller,
            onSubmitted: () {},
          ),
        ),
      ),
    );

    final field = tester.getRect(find.byType(TextField));
    final hint = tester.getRect(find.text('Friday night'));
    expect(field.height, 52);
    expect(hint.left - field.left, 14);
    // The filled box is the text plus equal padding, so it fills the field.
    expect(hint.top - field.top, closeTo(field.bottom - hint.bottom, 0.5));
  });
}
