import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../domain/models/cover_style.dart';
import '../theme/cover_palette.dart';
import 'artwork_image.dart';

/// A square cover. Always decorative: the title beside it says what it is.
class CoverArt extends StatelessWidget {
  const CoverArt({
    required this.style,
    required this.size,
    super.key,
    this.artworkUrl,
    this.radius = 0,
    this.showBackground = true,
  });

  /// The drawn cover, shown until [artworkUrl] has loaded.
  final CoverStyle style;
  final String? artworkUrl;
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
    child: switch (artworkUrl) {
      null => _drawn,
      final url => Image(
        image: artworkImage(
          url,
          pixels: size * MediaQuery.devicePixelRatioOf(context),
        ),
        // Video stills are wide. Show their middle.
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        // Keep the last picture while its replacement loads.
        gaplessPlayback: true,
        frameBuilder: (context, image, frame, wasThere) =>
            frame == null ? _drawn : image,
        errorBuilder: (context, error, stackTrace) => _drawn,
      ),
    },
  );

  Widget get _drawn => SvgPicture.asset(
    'assets/covers/${style.name}.svg',
    excludeFromSemantics: true,
  );
}
