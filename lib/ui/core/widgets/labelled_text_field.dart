import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

enum TextFieldKind { text, email, password, newPassword }

/// A dark text field with its label above it.
class LabelledTextField extends StatelessWidget {
  const LabelledTextField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.onSubmitted,
    super.key,
    this.gap = 8,
    this.kind = TextFieldKind.text,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final VoidCallback onSubmitted;
  final double gap;

  /// Picks the keyboard, and what the phone offers to fill in.
  final TextFieldKind kind;

  bool get _isPassword =>
      kind == TextFieldKind.password || kind == TextFieldKind.newPassword;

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
            obscureText: _isPassword,
            // A password or address is typed as it is.
            autocorrect: kind == TextFieldKind.text,
            enableSuggestions: kind == TextFieldKind.text,
            keyboardType: kind == TextFieldKind.email
                ? TextInputType.emailAddress
                : null,
            autofillHints: switch (kind) {
              TextFieldKind.text => null,
              TextFieldKind.email => const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              TextFieldKind.password => const [AutofillHints.password],
              TextFieldKind.newPassword => const [AutofillHints.newPassword],
            },
            textCapitalization: kind == TextFieldKind.text
                ? TextCapitalization.sentences
                : TextCapitalization.none,
            // Another field follows an address.
            textInputAction: kind == TextFieldKind.email
                ? TextInputAction.next
                : TextInputAction.done,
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
