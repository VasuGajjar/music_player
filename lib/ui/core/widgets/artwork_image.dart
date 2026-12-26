import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

/// Album art from [url], kept on the phone once fetched. Saved songs have theirs
/// in a file already.
///
/// Google's picture servers scale to order: `...=w544-h544-l90-rj` asks for 544
/// pixels, and `-p` to crop to a square instead of fitting inside one. [pixels]
/// picks the smallest usual size that is large enough.
ImageProvider artworkImage(String url, {required double pixels}) =>
    url.startsWith('file:')
    ? FileImage(File.fromUri(Uri.parse(url)))
    : CachedNetworkImageProvider(artworkUrlFor(url, pixels: pixels));

String artworkUrlFor(String url, {required double pixels}) {
  final size = _sizes.firstWhere((s) => s >= pixels, orElse: () => _sizes.last);
  return url.replaceFirstMapped(
    _sizeSuffix,
    (match) => '=w$size-h$size${match[1] ?? ''}-l90-rj',
  );
}

const _sizes = [120, 226, 544];
final _sizeSuffix = RegExp(r'=w\d+-h\d+(-p)?.*$');
