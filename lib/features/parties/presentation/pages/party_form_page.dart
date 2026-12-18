import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/parties/domain/party_use_cases.dart';
import 'package:smart_khata/features/parties/presentation/bloc/party_form_bloc.dart';

/// WF-021: add or edit a party. The opening balance is not a field here;
/// it is a separate financial action on the party page.
class PartyFormPage extends StatelessWidget {
  const PartyFormPage({this.returnPickedParty = false, super.key});

  /// Opened from inside an entry form: on save, return the new party's ID
  /// to the entry instead of opening its page.
  final bool returnPickedParty;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bloc = context.read<PartyFormBloc>();
    return BlocConsumer<PartyFormBloc, PartyFormState>(
      listenWhen: (a, b) =>
          a.status != b.status || a.duplicates != b.duplicates,
      listener: (context, state) async {
        if (state.duplicates.isNotEmpty) {
          await _confirmDuplicate(context, state);
          return;
        }
        if (state.status == SubmitStatus.success) {
          final id = state.savedPartyId;
          if (returnPickedParty && id != null) {
            // Back in the entry form the new party shows as chosen; a
            // floating message there would cover its Save button.
            context.pop(id);
            return;
          }
          showSavedMessage(context, l10n.partySaved);
          if (bloc.isEditing || id == null) {
            context.pop();
          } else {
            context.pushReplacement(AppRoutes.partyDetail(id));
          }
        }
      },
      builder: (context, state) => DiscardChangesGuard(
        isDirty: state.isDirty && state.status != SubmitStatus.success,
        child: AppScaffold(
          appBar: AppBar(
            title: Text(
              bloc.isEditing ? l10n.partyFormEditTitle : l10n.partyFormAddTitle,
            ),
          ),
          body: state.isLoading
              ? const LoadingView()
              : _FormBody(state: state, isEditing: bloc.isEditing),
        ),
      ),
    );
  }

  Future<void> _confirmDuplicate(
    BuildContext context,
    PartyFormState state,
  ) async {
    final l10n = context.l10n;
    final bloc = context.read<PartyFormBloc>();
    final saveAnyway = await showConfirmDialog(
      context,
      title: l10n.duplicatePhoneTitle,
      message: l10n.duplicatePhoneBody(
        state.duplicates.map((d) => d.name).join(', '),
      ),
      confirmLabel: l10n.actionSaveAnyway,
      cancelLabel: l10n.actionKeepEditing,
    );
    bloc.add(
      saveAnyway
          ? const PartyFormSubmitted(allowDuplicatePhone: true)
          : const PartyDuplicateDismissed(),
    );
  }
}

class _FormBody extends StatelessWidget {
  const _FormBody({required this.state, required this.isEditing});

  final PartyFormState state;
  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bloc = context.read<PartyFormBloc>();
    final input = state.input;
    String? errorFor(String field) {
      final error = state.errors[field];
      return error == null ? null : l10n.validationMessage(error);
    }

    void change(PartyInput next) => bloc.add(PartyFormChanged(next));
    final phoneFormatters = [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
    ];
    final failure = state.failure;
    final rolesError = state.errors[PartyFields.roles];

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppTextField(
                      label: l10n.partyNameLabel,
                      leadingIcon: AppIcons.user,
                      leadingTint: scheme.primary,
                      initialValue: input.name,
                      isRequired: true,
                      autofocus: !isEditing,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      maxLength: 80,
                      errorText: errorFor(PartyFields.name),
                      onChanged: (v) => change(input.copyWith(name: v)),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.partyRolesLabel,
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (i, role) in PartyRole.values.indexed) ...[
                            if (i > 0) const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: _RoleSelectorTile(
                                role: role,
                                label: l10n.roleLabel(role),
                                selected: input.roles.contains(role),
                                locked: state.lockedRoles.contains(role),
                                onTap: state.lockedRoles.contains(role)
                                    ? null
                                    : () {
                                        AppHaptics.selection();
                                        final selected = !input.roles.contains(
                                          role,
                                        );
                                        change(
                                          input.copyWith(
                                            roles: selected
                                                ? {...input.roles, role}
                                                : ({...input.roles}
                                                    ..remove(role)),
                                          ),
                                        );
                                      },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (rolesError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Text(
                          l10n.partyRolesRequired,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.error,
                          ),
                        ),
                      )
                    else if (state.lockedRoles.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Text(
                          l10n.partyRoleLocked,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SectionHeader(title: l10n.partyContactSection),
              AppCard(
                child: Column(
                  children: [
                    AppTextField(
                      label: l10n.phoneLabel,
                      leadingIcon: AppIcons.phone,
                      leadingTint: scheme.primary,
                      initialValue: input.phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      maxLength: 16,
                      inputFormatters: phoneFormatters,
                      errorText: errorFor(PartyFields.phone),
                      onChanged: (v) => change(input.copyWith(phone: v)),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: l10n.partyAltPhoneLabel,
                      leadingIcon: AppIcons.phone,
                      leadingTint: scheme.secondary,
                      initialValue: input.alternatePhone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      maxLength: 16,
                      inputFormatters: phoneFormatters,
                      errorText: errorFor(PartyFields.alternatePhone),
                      onChanged: (v) =>
                          change(input.copyWith(alternatePhone: v)),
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
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Column(
                  children: [
                    if (input.roles.contains(PartyRole.customer)) ...[
                      AppTextField(
                        label: l10n.partyCreditLimitLabel,
                        leadingIcon: AppIcons.creditLimit,
                        leadingTint: scheme.tertiary,
                        initialValue: input.creditLimitText,
                        helperText: l10n.partyCreditLimitHelper,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: const [AmountInputFormatter()],
                        errorText: errorFor(PartyFields.creditLimit),
                        onChanged: (v) =>
                            change(input.copyWith(creditLimitText: v)),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppTextField(
                      label: l10n.partyNotesLabel,
                      leadingIcon: AppIcons.stickyNote,
                      leadingTint: scheme.primary,
                      initialValue: input.notes,
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 3,
                      maxLength: 500,
                      onChanged: (v) => change(input.copyWith(notes: v)),
                    ),
                  ],
                ),
              ),
              if (!isEditing)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        AppIcons.info,
                        size: AppSizes.iconSm,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.partyOpeningHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
              label: l10n.actionSave,
              icon: AppIcons.check,
              isLoading: state.status == SubmitStatus.submitting,
              onPressed: () => bloc.add(const PartyFormSubmitted()),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoleSelectorTile extends StatelessWidget {
  const _RoleSelectorTile({
    required this.role,
    required this.label,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final PartyRole role;
  final String label;
  final bool selected;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    final tint = role == PartyRole.customer ? scheme.primary : scheme.secondary;
    final icon = role == PartyRole.customer
        ? AppIcons.customer
        : AppIcons.supplier;

    return Semantics(
      button: true,
      selected: selected,
      enabled: !locked,
      label: label,
      excludeSemantics: true,
      child: TactileScale(
        enabled: !locked,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          decoration: BoxDecoration(
            color: selected
                ? tint.withValues(alpha: isLight ? 0.12 : 0.24)
                : (isGlass
                      ? (isLight
                            ? Colors.white.withValues(alpha: 0.72)
                            : Colors.white.withValues(alpha: 0.08))
                      : scheme.surfaceContainerLowest),
            borderRadius: AppRadius.control,
            border: Border.all(
              color: selected
                  ? tint
                  : (isGlass
                        ? Colors.white.withValues(alpha: isLight ? 0.85 : 0.18)
                        : scheme.outlineVariant),
              width: selected ? 1.6 : AppBorders.hairline,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: AppRadius.control,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm + 2,
                ),
                child: Row(
                  children: [
                    IconMedallion(
                      icon: icon,
                      tint: tint,
                      size: 32,
                      iconSize: 16,
                      filled: selected,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: selected
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (selected)
                      Icon(
                        AppIcons.checkCircle,
                        size: AppSizes.iconSm,
                        color: tint,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
