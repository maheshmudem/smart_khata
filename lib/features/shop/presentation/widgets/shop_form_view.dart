import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/app/theme/shop_upi_cubit.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/qr/upi_uri.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/motion.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/shop/domain/shop_use_cases.dart';
import 'package:smart_khata/features/shop/presentation/bloc/shop_form_bloc.dart';

/// The shop details form (WF-002), used in setup and in Shop profile.
///
/// [header] sits above the fields; [showOpeningCash] adds the drawer-cash
/// field, which only makes sense when the shop is first created;
/// [showLivePreview] renders a live-updating holographic digital business card
/// with completeness meter and 1-tap visiting-card copy.
class ShopFormView extends StatelessWidget {
  const ShopFormView({
    required this.submitLabel,
    required this.onSaved,
    this.header,
    this.showOpeningCash = false,
    this.showLivePreview = false,
    this.secondaryAction,
    super.key,
  });

  final String submitLabel;
  final VoidCallback onSaved;
  final Widget? header;
  final bool showOpeningCash;
  final bool showLivePreview;

  /// Optional secondary CTA displayed below the primary submit button (used
  /// by onboarding setup for one-tap sample shop data).
  final Widget? secondaryAction;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ShopFormBloc, ShopFormState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == SubmitStatus.success) onSaved();
      },
      builder: (context, state) {
        if (state.isLoading) return const LoadingView();
        return DiscardChangesGuard(
          isDirty: state.isDirty && state.status != SubmitStatus.success,
          child: _Fields(
            state: state,
            header: header,
            submitLabel: submitLabel,
            showOpeningCash: showOpeningCash && !state.hasExistingShop,
            showLivePreview: showLivePreview,
            secondaryAction: secondaryAction,
          ),
        );
      },
    );
  }
}

class _Fields extends StatelessWidget {
  const _Fields({
    required this.state,
    required this.header,
    required this.submitLabel,
    required this.showOpeningCash,
    required this.showLivePreview,
    required this.secondaryAction,
  });

  final ShopFormState state;
  final Widget? header;
  final String submitLabel;
  final bool showOpeningCash;
  final bool showLivePreview;
  final Widget? secondaryAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final bloc = context.read<ShopFormBloc>();
    final input = state.input;
    final errors = state.errors;
    String? errorFor(String field) {
      final error = errors[field];
      return error == null ? null : l10n.validationMessage(error);
    }

    void change(ShopProfileInput next) => bloc.add(ShopFormChanged(next));
    final failure = state.failure;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              ?header,
              if (showLivePreview) ...[
                StaggeredEntrance(
                  child: _LiveMerchantBusinessCard(input: input),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              SectionHeader(
                title: l10n.profileSectionIdentity,
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  bottom: AppSpacing.xs,
                ),
              ),
              StaggeredEntrance(
                index: 1,
                child: AppCard(
                  child: Column(
                    children: [
                      AppTextField(
                        label: l10n.shopNameLabel,
                        leadingIcon: AppIcons.shop,
                        leadingTint: scheme.primary,
                        initialValue: input.name,
                        isRequired: true,
                        autofocus: input.name.isEmpty,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        maxLength: 80,
                        errorText: errorFor(ShopFields.name),
                        onChanged: (v) => change(input.copyWith(name: v)),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      // INR is fixed in V1: shown as a fact, not a field.
                      InfoRow(
                        icon: AppIcons.rupee,
                        label: l10n.currencyLabel,
                        value: l10n.currencyValue,
                      ),
                      if (showOpeningCash) ...[
                        const SizedBox(height: AppSpacing.md),
                        MoneyAmountField(
                          label: l10n.openingCashLabel,
                          helperText: l10n.openingCashHelper,
                          isRequired: false,
                          initialValue: state.openingCash,
                          onChanged: (m) => bloc.add(ShopOpeningCashChanged(m)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SectionHeader(title: l10n.shopContactSection),
              StaggeredEntrance(
                index: 2,
                child: AppCard(
                  child: Column(
                    children: [
                      AppTextField(
                        label: l10n.ownerNameLabel,
                        leadingIcon: AppIcons.user,
                        leadingTint: scheme.primary,
                        initialValue: input.ownerName,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        maxLength: 80,
                        onChanged: (v) => change(input.copyWith(ownerName: v)),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: l10n.phoneLabel,
                        leadingIcon: AppIcons.phone,
                        leadingTint: scheme.secondary,
                        initialValue: input.phone,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        maxLength: 16,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9+\s-]'),
                          ),
                        ],
                        errorText: errorFor(ShopFields.phone),
                        onChanged: (v) => change(input.copyWith(phone: v)),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: l10n.addressLabel,
                        leadingIcon: AppIcons.mapPin,
                        leadingTint: scheme.tertiary,
                        initialValue: input.address,
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 2,
                        maxLength: 200,
                        onChanged: (v) => change(input.copyWith(address: v)),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: l10n.localityLabel,
                        leadingIcon: AppIcons.building,
                        leadingTint: scheme.onSurfaceVariant,
                        initialValue: input.locality,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 80,
                        onChanged: (v) => change(input.copyWith(locality: v)),
                      ),
                    ],
                  ),
                ),
              ),
              if (showLivePreview) ...[
                const SizedBox(height: AppSpacing.md),
                const StaggeredEntrance(
                  index: 3,
                  child: _ShopUpiIdCard(),
                ),
              ],
            ],
          ),
        ),
        FormActionBar(
          children: [
            if (failure != null) ...[
              InlineError(message: l10n.failureMessage(failure)),
              const SizedBox(height: AppSpacing.md),
            ],
            AppPrimaryButton(
              label: submitLabel,
              isLoading: state.status == SubmitStatus.submitting,
              onPressed: () => bloc.add(const ShopFormSubmitted()),
            ),
            if (secondaryAction != null) ...[
              const SizedBox(height: AppSpacing.sm),
              secondaryAction!,
            ],
          ],
        ),
      ],
    );
  }
}

/// Interactive live holographic Merchant Visiting Card previewing edits as the
/// owner types, complete with dynamic monogram crest, animated completeness
/// gauge, and 1-tap visiting-card copy.
class _LiveMerchantBusinessCard extends StatelessWidget {
  const _LiveMerchantBusinessCard({required this.input});

  final ShopProfileInput input;

  Future<void> _copyCard(BuildContext context) async {
    final name = input.name.trim();
    if (name.isEmpty) return;
    final owner = input.ownerName.trim();
    final phone = input.phone.trim();
    final location = [
      if (input.address.trim().isNotEmpty) input.address.trim(),
      if (input.locality.trim().isNotEmpty) input.locality.trim(),
    ].join(', ');
    final buf = StringBuffer()..writeln(name);
    if (owner.isNotEmpty) buf.writeln(owner);
    if (phone.isNotEmpty) buf.writeln(ContactText.displayPhone(phone));
    if (location.isNotEmpty) buf.writeln(location);

    AppHaptics.confirm();
    await Clipboard.setData(ClipboardData(text: buf.toString().trimRight()));
    if (!context.mounted) return;
    showSavedMessage(context, context.l10n.shopCardCopied);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final name = input.name.trim();
    final owner = input.ownerName.trim();
    final phone = input.phone.trim();
    final address = input.address.trim();
    final locality = input.locality.trim();

    final filled = [
      name.isNotEmpty,
      owner.isNotEmpty,
      phone.isNotEmpty,
      address.isNotEmpty || locality.isNotEmpty,
    ].where((v) => v).length;
    const total = 4;
    final ratio = filled / total;
    final initials = name.isEmpty ? 'SK' : PartyAvatar.initialsOf(name);

    return GradientSurface(
      padding: EdgeInsets.zero,
      child: CustomPaint(
        painter: const _BusinessCardSheenPainter(),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.34),
                          Colors.white.withValues(alpha: 0.12),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      initials,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppGradients.onGradient,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.shopPreviewLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppGradients.onGradientMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          name.isEmpty ? l10n.shopPreviewPlaceholder : name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppGradients.onGradient,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (owner.isNotEmpty)
                          Text(
                            owner,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppGradients.onGradientMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (name.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.xs),
                    TactileScale(
                      scale: 0.94,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.38),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => unawaited(_copyCard(context)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  AppIcons.copy,
                                  size: 12,
                                  color: AppGradients.onGradient,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.actionCopyShopCard,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppGradients.onGradient,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (phone.isNotEmpty || locality.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm + 2),
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: AppSpacing.xs + 2,
                  children: [
                    if (phone.isNotEmpty)
                      _PreviewChip(
                        icon: AppIcons.phone,
                        label: ContactText.displayPhone(phone),
                      ),
                    if (locality.isNotEmpty)
                      _PreviewChip(
                        icon: AppIcons.mapPin,
                        label: locality,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AnimatedMetricBar(
                      ratio: ratio,
                      height: 5,
                      color: filled == total
                          ? const Color(0xFF6EE7B7)
                          : const Color(0xFF93C5FD),
                      trackColor: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Text(
                    l10n.profileDetailsProgress(filled, total),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppGradients.onGradientMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BusinessCardSheenPainter extends CustomPainter {
  const _BusinessCardSheenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final sheen = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.68, 0)
      ..quadraticBezierTo(
        size.width * 0.42,
        size.height * 0.45,
        0,
        size.height * 0.64,
      )
      ..close();
    canvas.drawPath(
      sheen,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.15),
            Colors.white.withValues(alpha: 0.02),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _BusinessCardSheenPainter old) => false;
}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: AppGradients.onGradientMuted),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppGradients.onGradient,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Optional Shop UPI ID card inside Shop Profile. Persists directly to
/// [ShopUpiCubit] (`app_settings.shop_upi_id`) when valid or cleared.
class _ShopUpiIdCard extends StatefulWidget {
  const _ShopUpiIdCard();

  @override
  State<_ShopUpiIdCard> createState() => _ShopUpiIdCardState();
}

class _ShopUpiIdCardState extends State<_ShopUpiIdCard> {
  final TextEditingController _controller = TextEditingController();
  bool _initialized = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  ShopUpiCubit? _maybeCubit(BuildContext context) {
    try {
      return context.read<ShopUpiCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _maybeCubit(context);
    if (cubit == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (!_initialized) {
      _initialized = true;
      _controller.text = cubit.state ?? '';
    }
    final current = _controller.text.trim();
    final isActive = UpiUriBuilder.isValidVpa(current);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            label: l10n.shopUpiIdLabel,
            helperText: l10n.shopUpiIdHelper,
            leadingIcon: AppIcons.upi,
            leadingTint: scheme.primary,
            controller: _controller,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            maxLength: 80,
            errorText: _error,
            onChanged: (raw) {
              final clean = UpiUriBuilder.normalizeVpa(raw);
              if (clean.isEmpty) {
                setState(() => _error = null);
                unawaited(cubit.setUpiId(null));
              } else if (UpiUriBuilder.isValidVpa(clean)) {
                setState(() => _error = null);
                unawaited(cubit.setUpiId(clean));
              } else {
                setState(() => _error = l10n.shopUpiIdInvalid);
              }
            },
          ),
          if (isActive) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(
                  AppIcons.shieldOk,
                  size: 14,
                  color: context.semanticColors.receivable,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.shopUpiQrActiveBadge,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: context.semanticColors.receivable,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
