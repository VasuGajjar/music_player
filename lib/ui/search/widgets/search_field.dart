import 'package:flutter/material.dart';

import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_icon.dart';

class SearchField extends StatelessWidget {
  const SearchField({required this.controller, super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.onInverseSurface;
    final style = context.text.bodyMedium!.copyWith(
      fontWeight: FontWeight.w500,
      color: ink,
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: context.colors.inverseSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        spacing: 10,
        children: [
          AppIcon(AppIcons.searchField, size: 20, color: ink),
          Expanded(
            child: Semantics(
              label: 'Search songs, artists and playlists',
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.search,
                cursorColor: ink,
                style: style,
                decoration: InputDecoration.collapsed(
                  hintText: 'Songs, artists or playlists',
                  hintStyle: style.copyWith(
                    color: context.appColors.hintOnLight,
                  ),
                ),
              ),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : TextButton(
                    onPressed: controller.clear,
                    style: TextButton.styleFrom(foregroundColor: ink),
                    child: const Text('Clear'),
                  ),
          ),
        ],
      ),
    );
  }
}
