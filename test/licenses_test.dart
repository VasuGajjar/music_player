import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/licenses.dart';

void main() {
  testWidgets('every extra licence can be read', (tester) async {
    registerLicenses();
    final entries = (await tester.runAsync(
      () => LicenseRegistry.licenses.toList(),
    ))!;
    String textOf(String name) => entries
        .firstWhere((e) => e.packages.contains(name))
        .paragraphs
        .map((p) => p.text)
        .join(' ');

    expect(textOf('NewPipeExtractor'), contains('GNU GENERAL PUBLIC LICENSE'));
    expect(textOf('Android libraries'), contains('OkHttp'));
    expect(textOf('Schibsted Grotesk'), contains('SIL OPEN FONT LICENSE'));
  });
}
