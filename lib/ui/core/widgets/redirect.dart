import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Leaves for [to] as soon as it is shown. For addresses that turn out to
/// point at nothing.
class Redirect extends StatefulWidget {
  const Redirect({required this.to, super.key});

  final String to;

  @override
  State<Redirect> createState() => _RedirectState();
}

class _RedirectState extends State<Redirect> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go(widget.to);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
