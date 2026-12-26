import 'package:flutter/material.dart';

import '../../../domain/models/cover_style.dart';
import '../widgets/artwork_image.dart';
import 'cover_palette.dart';

/// Repaints everything below it in a cover's colours: those of the artwork
/// once it has loaded, and of the drawn cover until then.
class CoverTheme extends StatefulWidget {
  const CoverTheme({
    required this.style,
    required this.builder,
    super.key,
    this.artworkUrl,
  });

  final CoverStyle style;
  final String? artworkUrl;

  /// Gets a context that has the colours already.
  final Widget Function(BuildContext context, CoverPalette palette) builder;

  /// The colours at [context], which must be below a [CoverTheme].
  static CoverPalette of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PaletteScope>()!.palette;

  @override
  State<CoverTheme> createState() => _CoverThemeState();
}

class _CoverThemeState extends State<CoverTheme> {
  /// By artwork, so the player opens in the colours the mini player found.
  static final _known = <String, CoverPalette>{};
  static const _maxKnown = 100;

  /// Colours don't need a large picture.
  static const _pixels = 120.0;

  CoverPalette get _palette =>
      _known[widget.artworkUrl] ?? CoverPalette.of(widget.style);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CoverTheme old) {
    super.didUpdateWidget(old);
    if (old.artworkUrl != widget.artworkUrl) _load();
  }

  Future<void> _load() async {
    final url = widget.artworkUrl;
    if (url == null || _known.containsKey(url)) return;
    try {
      final palette = await CoverPalette.from(
        artworkImage(url, pixels: _pixels),
      );
      if (_known.length >= _maxKnown) _known.remove(_known.keys.first);
      _known[url] = palette;
    } on Object {
      return; // No picture, no colours. The drawn cover's will do.
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = _palette;
    final text = theme.textTheme.apply(
      bodyColor: palette.ink,
      displayColor: palette.ink,
    );
    return _PaletteScope(
      palette: palette,
      child: Theme(
        data: theme.copyWith(
          textTheme: text,
          iconTheme: IconThemeData(color: palette.ink),
          textButtonTheme: TextButtonThemeData(
            style: theme.textButtonTheme.style!.copyWith(
              foregroundColor: WidgetStatePropertyAll(palette.ink),
              overlayColor: WidgetStatePropertyAll(
                palette.ink.withValues(alpha: 0.1),
              ),
            ),
          ),
        ),
        child: DefaultTextStyle(
          style: text.bodyMedium!,
          child: Builder(
            builder: (context) => widget.builder(context, palette),
          ),
        ),
      ),
    );
  }
}

class _PaletteScope extends InheritedWidget {
  const _PaletteScope({required this.palette, required super.child});

  final CoverPalette palette;

  @override
  bool updateShouldNotify(_PaletteScope old) => palette != old.palette;
}
