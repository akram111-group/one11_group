import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/presentation/routes/app_router.dart';

@RoutePage()
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.app_name),
      actions: [
        IconButton(
          tooltip: context.l10n.settings_title,
          onPressed: () => context.router.push(const SettingsRoute()),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    ),
    body: Center(
      child: Text(
        context.l10n.welcome_message,
        style: context.textStyles.headlineMedium,
      ),
    ),
  );
}
