import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/formatters.dart';
import '../../core/theme/theme_context.dart';
import '../cubit/player_cubit.dart';

/// Where the song is. Dragging previews a position; letting go seeks to it.
class SeekBar extends StatefulWidget {
  const SeekBar({super.key});

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  /// Seconds under the finger, while there is one.
  double? _dragged;

  @override
  Widget build(BuildContext context) {
    final (position, length) = context.select(
      (PlayerCubit cubit) => (cubit.state.position, cubit.state.length),
    );
    // Not known until the song has loaded, for some songs.
    final known = length != null && length.inSeconds > 0;
    final max = known ? length.inSeconds.toDouble() : 1.0;
    final seconds = (_dragged ?? position.inSeconds.toDouble()).clamp(0.0, max);
    final shown = Duration(seconds: seconds.round());
    final ink = IconTheme.of(context).color!;
    final timeStyle = context.text.bodySmall!.copyWith(
      fontWeight: FontWeight.w500,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      children: [
        SizedBox(
          height: 44,
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 6,
              activeTrackColor: ink,
              inactiveTrackColor: ink.withValues(alpha: 0.25),
              thumbColor: ink,
              disabledActiveTrackColor: ink.withValues(alpha: 0.25),
              disabledInactiveTrackColor: ink.withValues(alpha: 0.25),
              disabledThumbColor: ink,
              overlayColor: ink.withValues(alpha: 0.12),
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 8,
                elevation: 0,
                pressedElevation: 0,
              ),
              padding: EdgeInsets.zero,
            ),
            child: Slider(
              value: seconds,
              max: max,
              label: 'Position in song',
              semanticFormatterCallback: (value) =>
                  formatDuration(Duration(seconds: value.round())),
              onChanged: known
                  ? (value) => setState(() => _dragged = value)
                  : null,
              onChangeEnd: (value) {
                setState(() => _dragged = null);
                context.read<PlayerCubit>().seek(
                  Duration(seconds: value.round()),
                );
              },
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(formatDuration(shown), style: timeStyle),
            Text(known ? formatDuration(length) : '', style: timeStyle),
          ],
        ),
      ],
    );
  }
}
