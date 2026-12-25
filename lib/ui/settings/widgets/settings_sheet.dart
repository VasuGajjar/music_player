import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/downloads/downloads_cubit.dart';
import '../../core/formatters.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/setting_switch.dart';
import '../cubit/settings_cubit.dart';

Future<void> showSettingsSheet(BuildContext context) => showAppSheet(
  context,
  title: 'Settings',
  builder: (_) => const _SettingsSheet(),
);

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    final state = context.watch<SettingsCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        if (state.canSignIn)
          _AccountCard(signedIn: state.signedIn, onToggle: cubit.toggleSignIn),
        Column(
          // 16 in the design, where switches have no touch area around them.
          spacing: 16 - SettingSwitch.touchPadding,
          children: [
            SettingSwitch(
              title: 'Offline mode',
              subtitle: "Only play what's saved on this phone",
              value: state.offline,
              onChanged: cubit.setOffline,
            ),
            SettingSwitch(
              title: 'Save on Wi-Fi only',
              subtitle: 'Keeps downloads off mobile data',
              value: state.wifiOnly,
              onChanged: cubit.setWifiOnly,
            ),
            const _StorageRow(),
            const _AboutRow(),
          ],
        ),
        Text('Music comes from YouTube Music.', style: context.text.bodySmall),
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.signedIn, required this.onToggle});

  final bool signedIn;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          signedIn ? "You're signed in" : "You're using a guest profile",
          style: context.text.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          signedIn
              ? 'You can share your playlists, and they sync to your other '
                    'devices.'
              : 'Listening, saving and making playlists all work without an '
                    'account. Sign in to share playlists and sync them.',
          style: context.text.bodyMedium!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        PillButton(
          label: signedIn ? 'Sign out' : 'Sign in',
          background: context.colors.inverseSurface,
          foreground: context.colors.onInverseSurface,
          onPressed: onToggle,
        ),
      ],
    ),
  );
}

class _AboutRow extends StatelessWidget {
  const _AboutRow();

  @override
  Widget build(BuildContext context) => Row(
    spacing: 16,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('About Viber', style: context.text.titleSmall),
            Text(
              'Free software, not affiliated with YouTube',
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
      TextButton(
        onPressed: () => showLicensePage(
          context: context,
          applicationName: 'Viber',
          applicationLegalese:
              'Free software under the GNU General Public License, version 3. '
              'You may use, study, share and change it.\n\n'
              'Source code: github.com/VasuGajjar/music_player\n\n'
              'Not affiliated with or endorsed by YouTube or Google.',
        ),
        child: const Text('Licences'),
      ),
    ],
  );
}

class _StorageRow extends StatelessWidget {
  const _StorageRow();

  @override
  Widget build(BuildContext context) {
    final megabytes = context.select(
      (DownloadsCubit cubit) => cubit.state.megabytes,
    );
    return Row(
      spacing: 16,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Storage used', style: context.text.titleSmall),
              Text(storageUsed(megabytes), style: context.text.bodySmall),
            ],
          ),
        ),
        TextButton(
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.pop(context);
            router.go(Routes.saved);
          },
          child: const Text('Manage'),
        ),
      ],
    );
  }
}
