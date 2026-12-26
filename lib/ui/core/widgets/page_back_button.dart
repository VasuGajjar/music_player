import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import 'app_icon.dart';
import 'round_icon_button.dart';

/// Leads to the page this one was opened from, or the library if that isn't
/// known.
class PageBackButton extends StatelessWidget {
  const PageBackButton({super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    // Lines the arrow up with the content, not with its touch target.
    child: Transform.translate(
      offset: const Offset(-10, 0),
      child: RoundIconButton(
        icon: AppIcons.back,
        label: 'Back',
        iconSize: 24,
        onPressed: () => goBack(GoRouter.of(context)),
      ),
    ),
  );
}

/// What [PageBackButton] does.
void goBack(GoRouter router) =>
    router.canPop() ? router.pop() : router.go(Routes.library);
