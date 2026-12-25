import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../domain/models/cover_style.dart';
import '../theme/cover_palette.dart';

/// A square cover. Always decorative: the title beside it says what it is.
class CoverArt extends StatelessWidget {
  const CoverArt({
    required this.style,
    required this.size,
    super.key,
    this.radius = 0,
    this.showBackground = true,
  });

  final CoverStyle style;
  final double size;
  final double radius;

  /// Turn off where the surroundings already have the cover's colour.
  final bool showBackground;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    clipBehavior: radius > 0 ? Clip.antiAlias : Clip.none,
    decoration: BoxDecoration(
      color: showBackground ? CoverPalette.of(style).background : null,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: SvgPicture.asset(
      'assets/covers/${style.name}.svg',
      excludeFromSemantics: true,
    ),
  );
}
