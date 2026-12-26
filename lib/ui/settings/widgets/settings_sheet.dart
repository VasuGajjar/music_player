import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/session.dart';
import '../../../routing/routes.dart';
import '../../account/widgets/delete_account_sheet.dart';
import '../../account/widgets/sign_in_sheet.dart';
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
          state.signedIn
              ? _AccountCard(state: state, onSignOut: cubit.signOut)
              : _GuestCard(needsNewSignIn: state.session.needsNewSignIn),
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

/// For who isn't signed in.
class _GuestCard extends StatelessWidget {
  const _GuestCard({required this.needsNewSignIn});

  /// See [Session.needsNewSignIn].
  final bool needsNewSignIn;

  @override
  Widget build(BuildContext context) => _Card(
    title: needsNewSignIn
        ? "You've been signed out"
        : "You're using a guest profile",
    lines: [
      needsNewSignIn
          ? 'Sign in again to keep syncing your playlists.'
          : 'Listening, saving and making playlists all work without an '
                'account. Sign in to have your playlists and likes on all your '
                'phones.',
    ],
    actions: [
      PillButton(
        label: 'Sign in',
        background: context.colors.inverseSurface,
        foreground: context.colors.onInverseSurface,
        onPressed: () => showSignInSheet(context),
      ),
    ],
  );
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.state, required this.onSignOut});

  final SettingsState state;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => _Card(
    title: "You're signed in",
    lines: [?state.session.email, syncMessage(state.sync)],
    actions: [
      PillButton(
        label: 'Sign out',
        background: context.colors.inverseSurface,
        foreground: context.colors.onInverseSurface,
        onPressed: onSignOut,
      ),
      TextButton(
        onPressed: () => showDeleteAccountSheet(context),
        child: const Text('Delete account'),
      ),
    ],
  );
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.lines,
    required this.actions,
  });

  final String title;
  final List<String> lines;
  final List<Widget> actions;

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
          title,
          style: context.text.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
        ),
        for (final line in lines)
          Text(
            line,
            style: context.text.bodyMedium!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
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
