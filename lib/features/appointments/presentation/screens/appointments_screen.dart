import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/ext/build_context_ext.dart';

/// Navigation destination; the feature design and data will be added separately.
@RoutePage()
class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('appointments-empty-screen'),
    children: [
      AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: context.colors.homeBackground,
        surfaceTintColor: context.colors.homeBackground,
        title: Text(context.l10n.home_nav_appointments),
      ),
      const Expanded(child: SizedBox.expand()),
    ],
  );
}
