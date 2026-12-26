import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/ui/core/widgets/app_icon.dart';
import 'package:music_player/ui/core/widgets/cover_art.dart';

const _tint = Color(0xFFF2B441);

/// Renders [child] on a transparent 100×100 canvas and returns its raw pixels.
Future<ByteData> _pixels(WidgetTester tester, Widget child) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(key: key, child: child),
      ),
    ),
  );
  // SVG assets load on a real async queue, outside the test's fake clock.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    return image.toByteData(format: ui.ImageByteFormat.rawRgba);
  });
  return bytes!;
}

int _painted(ByteData pixels, [Color? only]) {
  var count = 0;
  for (var i = 0; i < pixels.lengthInBytes; i += 4) {
    if (pixels.getUint8(i + 3) != 255) continue;
    final color = Color.fromARGB(
      255,
      pixels.getUint8(i),
      pixels.getUint8(i + 1),
      pixels.getUint8(i + 2),
    );
    if (only == null || color == only) count++;
  }
  return count;
}

void main() {
  for (final icon in AppIcons.values) {
    testWidgets('icon ${icon.name} draws in the colour it is given', (
      tester,
    ) async {
      final pixels = await _pixels(
        tester,
        AppIcon(icon, size: 100, color: _tint),
      );

      expect(tester.takeException(), isNull);
      expect(_painted(pixels, _tint), greaterThan(200));
    });
  }

  for (final style in CoverStyle.values) {
    testWidgets('cover ${style.name} draws its artwork', (tester) async {
      final pixels = await _pixels(
        tester,
        CoverArt(style: style, size: 100, showBackground: false),
      );

      expect(tester.takeException(), isNull);
      expect(_painted(pixels), greaterThan(500));
    });
  }
}
