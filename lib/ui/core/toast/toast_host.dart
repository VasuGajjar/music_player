import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../theme/theme_context.dart';
import 'toast_cubit.dart';

/// Shows [ToastCubit]'s message over [child], including over sheets.
class ToastHost extends StatelessWidget {
  const ToastHost({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          minimum: const EdgeInsets.all(20),
          bottom: false,
          // Never block the controls underneath.
          child: IgnorePointer(
            child: BlocBuilder<ToastCubit, String?>(
              builder: (context, message) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: message == null
                    ? const SizedBox.shrink()
                    : _Toast(message, key: ValueKey(message)),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Toast extends StatelessWidget {
  const _Toast(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Material(
      color: context.colors.inverseSurface,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 600),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Text(
          message,
          style: context.text.titleSmall!.copyWith(
            color: context.colors.onInverseSurface,
          ),
        ),
      ),
    ),
  );
}
