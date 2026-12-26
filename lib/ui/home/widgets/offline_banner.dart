import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/theme_context.dart';
import '../../settings/cubit/settings_cubit.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("You're offline", style: context.text.titleSmall),
              Text(
                'Everything here is saved on this phone.',
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => context.read<SettingsCubit>().setOffline(false),
          child: const Text('Go online'),
        ),
      ],
    ),
  );
}
