import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The design's own icon set, in `assets/icons/`.
enum AppIcons {
  account,
  add,
  back,
  close,
  drag,
  edit,
  home,
  library,
  like,
  liked,
  loop,
  loopSong('loop_song'),
  next,
  pause,
  play,
  previous,
  queue,
  remove,
  save,
  search,
  searchField('search_field'),
  shuffle;

  const AppIcons([this._file]);

  final String? _file;

  String get asset => 'assets/icons/${_file ?? name}.svg';
}

class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size = 24, this.color});

  final AppIcons icon;
  final double size;

  /// Defaults to the surrounding [IconTheme]'s colour.
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    icon.asset,
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(
      color ?? IconTheme.of(context).color!,
      BlendMode.srcIn,
    ),
    excludeFromSemantics: true,
  );
}
