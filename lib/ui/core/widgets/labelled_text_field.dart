import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// A dark text field with its label above it.
class LabelledTextField extends StatelessWidget {
  const LabelledTextField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.onSubmitted,
    super.key,
    this.gap = 8,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final VoidCallback onSubmitted;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final style = context.text.bodyMedium!.copyWith(
      fontWeight: FontWeight.w500,
      color: context.colors.onSurface,
    );
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: [
          Text(label, style: context.text.titleSmall),
          TextField(
            controller: controller,
            onSubmitted: (_) => onSubmitted(),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            style: style,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: style.copyWith(color: context.appColors.muted),
              filled: true,
              fillColor: context.colors.surface,
              constraints: const BoxConstraints(minHeight: 52),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
                gapPadding: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
