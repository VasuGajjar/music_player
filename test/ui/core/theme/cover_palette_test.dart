import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/ui/core/theme/cover_palette.dart';

void main() {
  const orange = Color(0xFFD9662B);
  const night = Color(0xFF1B2A41);

  testWidgets('pixels give the same colours as the picture they are from', (
    tester,
  ) async {
    await tester.runAsync(() async {
      // Two thirds orange, one third dark blue.
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..drawColor(orange, BlendMode.src)
        ..drawRect(const Rect.fromLTWH(0, 0, 60, 20), Paint()..color = night);
      final picture = await recorder.endRecording().toImage(60, 60);
      final png = await picture.toByteData(format: ui.ImageByteFormat.png);
      final pixels = Uint32List.fromList([
        for (var i = 0; i < 60 * 60; i++)
          i < 60 * 20 ? night.toARGB32() : orange.toARGB32(),
      ]);

      final expected = await CoverPalette.from(
        MemoryImage(png!.buffer.asUint8List()),
      );
      final palette = await CoverPalette.fromPixels(pixels);
      expect(palette.background, expected.background);
      expect(palette.ink, expected.ink);
    });
  });
}
