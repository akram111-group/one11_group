import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../core/presentation/routes/app_router.dart';
import '../domain/entities/service_slug.dart';

/// One destination per service across Home, search and the full catalogue.
class ServiceNavigation {
  bool _opening = false;

  Future<void> open(
    BuildContext context,
    String slug,
    String arabicName,
  ) async {
    if (_opening) return;
    _opening = true;
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      final route = switch (slug) {
        'citizenship' ||
        'citizenship-by-investment' => const CitizenshipRoute(),
        ServiceSlug.estate ||
        ServiceSlug.estateAlias => const RealEstateRoute(),
        'visa-information' => VisaRoute(),
        _ => ServiceDetailRoute(slug: slug, arabicName: arabicName),
      };
      await context.router.root.push(route);
    } finally {
      _opening = false;
    }
  }
}
