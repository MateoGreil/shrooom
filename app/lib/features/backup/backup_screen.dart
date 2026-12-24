import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/backup/backup_model.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/buttons.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dataTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          children: [
            if (_busy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
            ],
            _BackupCard(
              title: l10n.backupExportTitle,
              description: l10n.backupExportDescription,
              actionLabel: l10n.backupExportAction,
              primary: true,
              onPressed: _busy ? null : _export,
            ),
            const SizedBox(height: 16),
            _BackupCard(
              title: l10n.backupImportTitle,
              description: l10n.backupImportDescription,
              actionLabel: l10n.backupImportAction,
              primary: false,
              onPressed: _busy ? null : _import,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export() async {
    final l10n = AppLocalizations.of(context);
    final service = ref.read(backupServiceProvider);
    final picker = ref.read(backupFilePickerProvider);
    setState(() => _busy = true);
    try {
      final bytes = await service.createBackup();
      if (!mounted) return;
      final timestamp = DateFormat('yyyy-MM-dd-HH-mm-ss')
          .format(DateTime.now());
      final saved = await picker.saveBackup(
        fileName: 'shrooom-backup-$timestamp.zip',
        bytes: bytes,
        dialogTitle: l10n.backupPickerExportTitle,
      );
      if (mounted && saved) _showMessage(l10n.backupExportSuccess);
    } catch (_) {
      if (mounted) _showMessage(l10n.backupExportError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.backupImportConfirmTitle),
        content: Text(l10n.backupImportConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.backupImportConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final service = ref.read(backupServiceProvider);
    final picker = ref.read(backupFilePickerProvider);
    final photoBoot = ref.read(photoBootProvider.future);
    setState(() => _busy = true);
    try {
      await photoBoot;
      if (!mounted) return;
      final bytes = await picker.pickBackup(
        dialogTitle: l10n.backupPickerImportTitle,
      );
      if (bytes == null || !mounted) return;
      await service.restoreBackup(bytes);
      if (mounted) _showMessage(l10n.backupImportSuccess);
    } on BackupFormatException {
      if (mounted) _showMessage(l10n.backupImportInvalid);
    } catch (_) {
      if (mounted) _showMessage(l10n.backupImportError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _BackupCard extends StatelessWidget {
  const _BackupCard({
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.primary,
    required this.onPressed,
  });

  final String title;
  final String description;
  final String actionLabel;
  final bool primary;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            description,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 20),
          if (primary)
            PrimaryButton(label: actionLabel, onPressed: onPressed)
          else
            SecondaryButton(label: actionLabel, onPressed: onPressed),
        ],
      ),
    );
  }
}
