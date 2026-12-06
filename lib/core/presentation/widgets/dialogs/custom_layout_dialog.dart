import 'package:flutter/material.dart';

class CustomLayoutDialog extends StatelessWidget {
  const CustomLayoutDialog({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
  });
  final String title;
  final Widget child;
  final List<Widget> actions;
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
  }) => showDialog<T>(context: context, builder: builder);
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(title),
    content: SingleChildScrollView(child: child),
    actions: actions,
  );
}
