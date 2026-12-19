import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/platform/share_service.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/khata_book_card.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/backup/domain/backup_vault.dart';

/// Offline Backup, Verified Restore & Accountant CSV Export Vault.
///
/// Works 100% offline using SQLite `VACUUM INTO` snapshots, pure-Dart SHA-256
/// integrity checks, Android `MediaStore.Downloads`, `FileProvider`, and SAF
/// document picking — zero `INTERNET` or runtime storage permissions.
class BackupVaultPage extends StatefulWidget {
  const BackupVaultPage({
    required this.vault,
    required this.onAppRestored,
    super.key,
  });

  final BackupVaultRepository vault;
  final VoidCallback onAppRestored;

  @override
  State<BackupVaultPage> createState() => _BackupVaultPageState();
}

class _BackupVaultPageState extends State<BackupVaultPage> {
  late Stream<Result<BackupVaultOverview>> _overviewStream;
  bool _busy = false;
  CreatedBackup? _lastBackup;

  @override
  void initState() {
    super.initState();
    _overviewStream = widget.vault.watchOverview();
  }

  @override
  void didUpdateWidget(covariant BackupVaultPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vault != widget.vault) {
      _overviewStream = widget.vault.watchOverview();
    }
  }

  Future<void> _createBackup({required bool shareAfter}) async {
    if (_busy) return;
    setState(() => _busy = true);
    AppHaptics.confirm();
    try {
      final res = await widget.vault.createBackup();
      if (!mounted) return;
      final l10n = context.l10n;
      switch (res) {
        case Err(:final failure):
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.failureMessage(failure))),
          );
        case Ok(value: final created):
          setState(() => _lastBackup = created);
          final saved = await PlatformShareService.saveDownloadFile(
            bytes: created.bytes,
            fileName: created.fileName,
            mimeType: 'application/octet-stream',
          );
          if (!mounted) return;
          if (shareAfter) {
            await PlatformShareService.shareFile(
              bytes: created.bytes,
              fileName: created.fileName,
              mimeType: 'application/octet-stream',
              text: l10n.vaultTitle,
            );
            if (mounted) {
              showSavedMessage(context, l10n.vaultBackupReadyShare);
            }
          } else if (saved) {
            showSavedMessage(
              context,
              l10n.vaultBackupSaved(created.fileName),
            );
          } else {
            await PlatformShareService.shareFile(
              bytes: created.bytes,
              fileName: created.fileName,
              mimeType: 'application/octet-stream',
              text: l10n.vaultTitle,
            );
            if (mounted) {
              showSavedMessage(context, l10n.vaultBackupReadyShare);
            }
          }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareLastBackup() async {
    final backup = _lastBackup;
    if (backup == null) {
      await _createBackup(shareAfter: true);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await PlatformShareService.shareFile(
        bytes: backup.bytes,
        fileName: backup.fileName,
        mimeType: 'application/octet-stream',
        text: context.l10n.vaultTitle,
      );
      if (mounted) {
        showSavedMessage(context, context.l10n.vaultBackupReadyShare);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv({required bool share}) async {
    if (_busy) return;
    setState(() => _busy = true);
    AppHaptics.confirm();
    try {
      final res = await widget.vault.buildAccountantCsv();
      if (!mounted) return;
      final l10n = context.l10n;
      switch (res) {
        case Err(:final failure):
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.failureMessage(failure))),
          );
        case Ok(value: final file):
          if (file.rowCount == 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.vaultCsvEmpty)),
            );
            return;
          }
          if (share) {
            await PlatformShareService.shareFile(
              bytes: file.bytes,
              fileName: file.fileName,
              mimeType: 'text/csv',
              text: l10n.vaultActionExportCsv,
            );
            if (mounted) {
              showSavedMessage(context, l10n.shareSheetOpened);
            }
          } else {
            final saved = await PlatformShareService.saveDownloadFile(
              bytes: file.bytes,
              fileName: file.fileName,
              mimeType: 'text/csv',
            );
            if (!mounted) return;
            if (saved) {
              showSavedMessage(context, l10n.vaultCsvSaved(file.rowCount));
            } else {
              await PlatformShareService.shareFile(
                bytes: file.bytes,
                fileName: file.fileName,
                mimeType: 'text/csv',
                text: l10n.vaultActionExportCsv,
              );
              if (mounted) {
                showSavedMessage(context, l10n.shareSheetOpened);
              }
            }
          }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickAndRestore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final stagedPath = await PlatformShareService.pickBackupFile();
      if (!mounted || stagedPath == null || stagedPath.isEmpty) return;

      final inspectRes = await widget.vault.inspectBackupFile(stagedPath);
      if (!mounted) return;
      final l10n = context.l10n;
      switch (inspectRes) {
        case Err():
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.vaultRestoreInvalid)),
          );
        case Ok(value: final preview):
          final confirmed = await _showRestorePreviewSheet(preview);
          if (!confirmed || !mounted) return;
          final restored = await widget.vault.restoreFromStagedFile(stagedPath);
          if (!mounted) return;
          switch (restored) {
            case Ok():
              AppHaptics.confirm();
              showSavedMessage(context, l10n.vaultRestoreDone);
              widget.onAppRestored();
            case Err(:final failure):
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.failureMessage(failure))),
              );
          }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _showRestorePreviewSheet(RestorePreview preview) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final l10n = ctx.l10n;
        final theme = Theme.of(ctx);
        final scheme = theme.colorScheme;
        return GlassSheetFrame(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(AppIcons.shieldWarn, color: scheme.error, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.vaultRestorePreviewTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.vaultRestorePreviewBody,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.vaultRestoreShopLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          preview.shopName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.vaultRecordsSummary(
                            preview.counts.parties,
                            preview.counts.transactions,
                            preview.counts.dailyClosings,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.vaultChecksumTag(preview.shortChecksum),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.error,
                      foregroundColor: scheme.onError,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                    icon: const Icon(AppIcons.upload, size: 18),
                    label: Text(l10n.vaultRestoreConfirm),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(l10n.actionCancel),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final tag = Localizations.localeOf(context).toLanguageTag();

    return AppScaffold(
      appBar: AppBar(title: Text(l10n.vaultTitle)),
      body: StreamBuilder<Result<BackupVaultOverview>>(
        stream: _overviewStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const LoadingView();
          final res = snapshot.data!;
          if (res case Err(:final failure)) {
            return ErrorView(
              message: l10n.failureMessage(failure),
              onRetry: () => setState(() {
                _overviewStream = widget.vault.watchOverview();
              }),
            );
          }
          final overview = res.valueOrNull!;
          final latest = overview.latestVerified;
          final latestDate = latest == null
              ? null
              : DateFormat.yMMMd(
                  tag,
                ).add_jm().format(latest.createdAt.toLocal());

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              // Hero vault health ledger pass.
              KhataBookCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            latest != null
                                ? AppIcons.shieldOk
                                : AppIcons.shieldWarn,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                latestDate != null
                                    ? l10n.vaultHealthBackedUp(latestDate)
                                    : l10n.vaultHealthNever,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.vaultRecordsSummary(
                                  overview.currentCounts.parties,
                                  overview.currentCounts.transactions,
                                  overview.currentCounts.dailyClosings,
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.84),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (latest == null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.vaultHealthNeverHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.84),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppPrimaryButton(
                label: l10n.vaultActionBackupNow,
                icon: AppIcons.download,
                isLoading: _busy,
                onPressed: _busy
                    ? null
                    : () => _createBackup(shareAfter: false),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: AppSecondaryButton(
                      label: l10n.vaultActionShareLast,
                      icon: AppIcons.remind,
                      onPressed: _busy ? null : _shareLastBackup,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppSecondaryButton(
                      label: l10n.vaultActionRestore,
                      icon: AppIcons.upload,
                      onPressed: _busy ? null : _pickAndRestore,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              // Accountant / CA CSV Register card.
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: semantic.receivable.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            AppIcons.spreadsheet,
                            size: 20,
                            color: semantic.receivable,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.vaultActionExportCsv,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.vaultCsvSubtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _exportCsv(share: false),
                            icon: const Icon(AppIcons.download, size: 16),
                            label: Text(l10n.actionSaveBillImage),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: _busy
                                ? null
                                : () => _exportCsv(share: true),
                            icon: const Icon(AppIcons.remind, size: 16),
                            label: Text(l10n.actionShareBill),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SectionHeader(title: l10n.vaultHistoryHeading),
              if (overview.history.isEmpty)
                AppCard(
                  child: Text(
                    l10n.vaultHistoryEmpty,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (idx, item) in overview.history.indexed) ...[
                        if (idx > 0) const Divider(height: 1, indent: 56),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm + 2,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                item.status == BackupStatus.failed
                                    ? AppIcons.shieldWarn
                                    : AppIcons.shieldOk,
                                size: 20,
                                color: item.status == BackupStatus.failed
                                    ? scheme.error
                                    : semantic.receivable,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      DateFormat.yMMMd(tag).add_jm().format(
                                        item.createdAt.toLocal(),
                                      ),
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.vaultRecordsSummary(
                                        item.counts.parties,
                                        item.counts.transactions,
                                        item.counts.dailyClosings,
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.onSurface.withValues(
                                    alpha: 0.06,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                                child: Text(
                                  l10n.vaultChecksumTag(item.shortChecksum),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
