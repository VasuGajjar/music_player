import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

/// Album art from [url], kept on the phone once fetched.
///
/// Google's picture servers scale to order: `...=w544-h544-l90-rj` asks for 544
/// pixels. [pixels] picks the smallest usual size that is large enough.
ImageProvider artworkImage(String url, {required double pixels}) =>
    CachedNetworkImageProvider(artworkUrlFor(url, pixels: pixels));

String artworkUrlFor(String url, {required double pixels}) {
  final size = _sizes.firstWhere((s) => s >= pixels, orElse: () => _sizes.last);
  return url.replaceFirst(_sizeSuffix, '=w$size-h$size-l90-rj');
}

const _sizes = [120, 226, 544];
final _sizeSuffix = RegExp(r'=w\d+-h\d+.*$');
