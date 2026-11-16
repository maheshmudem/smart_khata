import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/state_views.dart';

/// Shown for an address the app does not have, in the owner's language,
/// with one way out. Without it go_router shows its own English page.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: EmptyState(
          icon: Icons.search_off,
          title: l10n.pageNotFoundTitle,
          actionLabel: l10n.actionGoHome,
          onAction: () => context.go(AppRoutes.home),
        ),
      ),
    );
  }
}
