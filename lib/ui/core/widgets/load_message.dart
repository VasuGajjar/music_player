import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// Stands in for music that is still loading.
class LoadingMessage extends StatelessWidget {
  const LoadingMessage({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 32),
    child: Center(
      child: CircularProgressIndicator(semanticsLabel: 'Loading music'),
    ),
  );
}

/// Stands in for music that could not be loaded.
class LoadFailureMessage extends StatelessWidget {
  const LoadFailureMessage({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          "Couldn't load music.",
          style: context.text.bodyMedium!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ),
      TextButton(onPressed: onRetry, child: const Text('Try again')),
    ],
  );
}
