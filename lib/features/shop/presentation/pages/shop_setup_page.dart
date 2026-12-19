import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/localization/locale_cubit.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/app/theme/shop_upi_cubit.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:smart_khata/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:smart_khata/features/settings/domain/sample_data_seeder.dart';
import 'package:smart_khata/features/shop/presentation/widgets/shop_form_view.dart';

/// WF-002: shop setup. The `ShopFormBloc` is provided by the route.
///
/// Includes an optional one-tap offline sample data loader so merchants can
/// immediately explore Smart Khata with realistic Kirana shop books.
class ShopSetupPage extends StatefulWidget {
  const ShopSetupPage({this.seedSampleData, super.key});

  final SeedSampleShopData? seedSampleData;

  @override
  State<ShopSetupPage> createState() => _ShopSetupPageState();
}

class _ShopSetupPageState extends State<ShopSetupPage> {
  bool _seeding = false;

  Future<void> _loadSampleShop() async {
    final seeder = widget.seedSampleData;
    if (seeder == null || _seeding) return;
    setState(() => _seeding = true);

    var localeCode = 'en';
    try {
      localeCode = context.read<LocaleCubit>().state.languageCode;
    } on ProviderNotFoundException {
      localeCode = 'en';
    }

    final result = await seeder(localeCode: localeCode);
    if (!mounted) return;
    switch (result) {
      case Ok():
        AppHaptics.confirm();
        try {
          await context.read<ShopUpiCubit>().reload();
        } on ProviderNotFoundException {
          // Optional in standalone widget tests.
        }
        if (!mounted) return;
        try {
          await context.read<OnboardingCubit>().complete();
        } on ProviderNotFoundException {
          if (mounted) context.go(AppRoutes.onboardingDone);
        }
        if (mounted) {
          showSavedMessage(context, context.l10n.sampleDataLoadedMessage);
        }
      case Err(:final failure):
        setState(() => _seeding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.failureMessage(failure))),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppScaffold(
      appBar: AppBar(),
      body: ShopFormView(
        submitLabel: l10n.actionContinue,
        showOpeningCash: true,
        header: OnboardingHeader(
          step: 2,
          icon: AppIcons.shop,
          title: l10n.shopSetupTitle,
          subtitle: l10n.shopSetupSubtitle,
        ),
        secondaryAction: widget.seedSampleData == null
            ? null
            : AppSecondaryButton(
                label: l10n.sampleDataTryAction,
                icon: AppIcons.sampleData,
                isLoading: _seeding,
                onPressed: () => unawaited(_loadSampleShop()),
              ),
        // Success is reported only after the shop row has committed.
        onSaved: () => context.go(AppRoutes.onboardingDone),
      ),
    );
  }
}
