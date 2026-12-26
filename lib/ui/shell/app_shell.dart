import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/theme_context.dart';
import '../core/widgets/app_icon.dart';
import 'mini_player.dart';

const _searchTab = 1;

/// The three tabs, with the mini player above them.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    // Only Search types into the page itself. Elsewhere the keyboard belongs
    // to a sheet on top, and nothing down here should move.
    final searching = shell.currentIndex == _searchTab;
    final typing = searching && MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(0);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: searching,
        body: Column(
          children: [
            Expanded(child: shell),
            if (!typing) ...[
              const MiniPlayer(),
              // NavigationBar pads itself for the status bar too, which is
              // nowhere near it here.
              MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: _Tabs(
                  currentIndex: shell.currentIndex,
                  onSelected: (index) => shell.goBranch(
                    index,
                    // Tapping the open tab goes back to its first screen.
                    initialLocation: index == shell.currentIndex,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.currentIndex, required this.onSelected});

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    Color color(Set<WidgetState> states) =>
        states.contains(WidgetState.selected)
        ? context.colors.onSurface
        : context.appColors.muted;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: max(0, 12 - bottomInset)),
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          height: 64,
          elevation: 0,
          backgroundColor: context.colors.surface,
          indicatorColor: Colors.transparent,
          labelPadding: EdgeInsets.zero,
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(color: color(states)),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => context.text.labelSmall!.copyWith(color: color(states)),
          ),
        ),
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: onSelected,
          destinations: const [
            NavigationDestination(icon: AppIcon(AppIcons.home), label: 'Home'),
            NavigationDestination(
              icon: AppIcon(AppIcons.search),
              label: 'Search',
            ),
            NavigationDestination(
              icon: AppIcon(AppIcons.library),
              label: 'Library',
            ),
          ],
        ),
      ),
    );
  }
}
