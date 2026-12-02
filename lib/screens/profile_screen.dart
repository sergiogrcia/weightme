import 'package:flutter/material.dart';

import '../services/weight_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.weightService, super.key});

  final WeightService weightService;

  // IMPORTAR DATOS

  Future<void> _importData(BuildContext context) async {
    final format = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: Text('Importar datos', style: AppTypography.titleMedium),
        content: const Text(
          'Selecciona el formato del archivo que quieres importar.',
          style: AppTypography.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'json'),
            child: const Text('JSON'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'csv'),
            child: const Text('CSV'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );

    if (format == null || !context.mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: Text('Sustituir registros', style: AppTypography.titleMedium),
        content: const Text(
          'Los registros actuales serán sustituidos por los del archivo seleccionado. Esta acción no se puede deshacer.',
          style: AppTypography.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    try {
      final success = format == 'json'
          ? await weightService.importBackupFromFile()
          : await weightService.importCsvFromFile();

      if (!context.mounted) return;

      _showMessage(
        context,
        success
            ? 'Datos importados correctamente.'
            : 'No se pudo importar el archivo o se canceló la operación.',
        success: success,
      );
    } catch (e) {
      if (!context.mounted) return;

      _showMessage(context, 'Error al importar los datos: $e', success: false);
    }
  }

  // EXPORTAR DATOS

  Future<void> _exportData(BuildContext context) async {
    final format = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: Text('Exportar datos', style: AppTypography.titleMedium),
        content: const Text(
          'Selecciona el formato en el que quieres guardar tus registros.',
          style: AppTypography.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'json'),
            child: const Text('JSON'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'csv'),
            child: const Text('CSV'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );

    if (format == null || !context.mounted) return;

    try {
      final filePath = format == 'json'
          ? await weightService.exportBackupFile()
          : await weightService.exportCsvFile();

      if (!context.mounted) return;

      if (filePath != null) {
        _showMessage(
          context,
          'Archivo exportado correctamente.',
          success: true,
        );
      }
    } catch (e) {
      if (!context.mounted) return;

      _showMessage(context, 'Error al exportar los datos: $e', success: false);
    }
  }

  // RESTABLECER DATOS

  Future<void> _resetData(BuildContext context) async {
    final firstConfirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: Text('Restablecer datos', style: AppTypography.titleMedium),
        content: const Text(
          'Se eliminarán todos tus registros de peso y notas. Esta acción no se puede deshacer.',
          style: AppTypography.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );

    if (firstConfirmation != true || !context.mounted) return;

    final secondConfirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: Text(
          '¿Estás completamente seguro?',
          style: AppTypography.titleMedium,
        ),
        content: const Text(
          'Todos los registros desaparecerán permanentemente. Te recomendamos exportar una copia de seguridad antes de continuar.',
          style: AppTypography.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Eliminar todo'),
          ),
        ],
      ),
    );

    if (secondConfirmation != true || !context.mounted) return;

    try {
      await weightService.resetAllData();

      if (!context.mounted) return;

      _showMessage(
        context,
        'Todos los registros han sido eliminados.',
        success: true,
      );
    } catch (e) {
      if (!context.mounted) return;

      _showMessage(
        context,
        'No se pudieron restablecer los datos: $e',
        success: false,
      );
    }
  }

  // MENSAJES

  void _showMessage(
    BuildContext context,
    String message, {
    required bool success,
  }) {
    final foregroundColor = success ? AppColors.background : AppColors.error;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                success
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
                color: foregroundColor,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: AppTypography.bodySmall.copyWith(
                    color: foregroundColor,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: success ? AppColors.primary : AppColors.surfaceHigh,
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          duration: const Duration(seconds: 3),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.mobileMargin,
            0,
            AppSpacing.mobileMargin,
            AppSpacing.sm,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.mobileMargin,
          AppSpacing.md,
          AppSpacing.mobileMargin,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _RemindersCard(),
            const SizedBox(height: AppSpacing.md),
            _DataManagementCard(
              onImport: () => _importData(context),
              onExport: () => _exportData(context),
              onReset: () => _resetData(context),
            ),
          ],
        ),
      ),
    );
  }
}

// RECORDATORIOS

class _RemindersCard extends StatelessWidget {
  const _RemindersCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: AppRadius.card,
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: .2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.notifications_none_rounded, color: AppColors.primary),
              SizedBox(width: AppSpacing.xs),
              Text('Recordatorios', style: AppTypography.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recordatorios diarios',
                      style: AppTypography.bodyLarge,
                    ),
                    SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Recibe un aviso para registrar tu peso.',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHighest,
                  borderRadius: AppRadius.pill,
                ),
                child: Text(
                  'Próximamente',
                  style: AppTypography.labelCaps.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// GESTIÓN DE DATOS

class _DataManagementCard extends StatelessWidget {
  const _DataManagementCard({
    required this.onImport,
    required this.onExport,
    required this.onReset,
  });

  final VoidCallback onImport;
  final VoidCallback onExport;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: AppRadius.card,
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: .2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.storage_rounded, color: AppColors.primary),
              SizedBox(width: AppSpacing.xs),
              Text('Gestión de datos', style: AppTypography.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Importa, exporta o elimina tus registros.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          _DataAction(
            icon: Icons.file_upload_outlined,
            title: 'Importar datos',
            description: 'JSON o CSV',
            onTap: onImport,
          ),
          const SizedBox(height: AppSpacing.sm),
          _DataAction(
            icon: Icons.file_download_outlined,
            title: 'Exportar datos',
            description: 'Guardar una copia en JSON o CSV',
            onTap: onExport,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(color: AppColors.outlineVariant),
          ),
          _DataAction(
            icon: Icons.delete_outline_rounded,
            title: 'Restablecer datos',
            description: 'Eliminar todos los registros',
            onTap: onReset,
            isDestructive: true,
          ),
        ],
      ),
    );
  }
}

// ACCIÓN INDIVIDUAL

class _DataAction extends StatelessWidget {
  const _DataAction({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? AppColors.error : AppColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.all(AppRadius.medium),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.sm,
            horizontal: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.bodyLarge.copyWith(
                        color: isDestructive ? color : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(description, style: AppTypography.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
