import 'package:flutter/material.dart';

import '../services/weight_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../widgets/weight_evolution_chart.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.weightService,
    required this.onAddWeight,
    super.key,
  });

  final WeightService weightService;
  final VoidCallback onAddWeight;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedPeriod = '1M';

  @override
  Widget build(BuildContext context) {
    final service = widget.weightService;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const _TopBar(),
          Expanded(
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
                  Text(
                    'Resumen',
                    style: AppTypography.headlineLarge.copyWith(
                      fontSize: 28,
                      height: 36 / 28,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    'Tu evolución de un vistazo.',
                    style: AppTypography.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Peso actual
                  _CurrentWeightCard(weightService: service),

                  const SizedBox(height: AppSpacing.md),

                  // Gráfica de evolución
                  _ChartCard(
                    selectedPeriod: _selectedPeriod,
                    weightService: service,
                    onPeriodChanged: (period) {
                      setState(() => _selectedPeriod = period);
                    },
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Últimos registros
                  _RecentEntriesSection(weightService: service),

                  const SizedBox(height: AppSpacing.lg),

                  // Acción principal
                  _LogWeightButton(onPressed: widget.onAddWeight),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mobileMargin),
      color: AppColors.background.withValues(alpha: .9),
      child: const Row(
        children: [
          Icon(Icons.show_chart_rounded, color: AppColors.primary, size: 26),
          SizedBox(width: AppSpacing.xs),
          Text('WeightMe', style: AppTypography.titleMedium),
        ],
      ),
    );
  }
}

class _CurrentWeightCard extends StatelessWidget {
  const _CurrentWeightCard({required this.weightService});

  final WeightService weightService;

  @override
  Widget build(BuildContext context) {
    final entries = weightService.entries;
    final hasEntries = entries.isNotEmpty;
    final hasWeeklyChange = entries.length >= 2;

    final weeklyChange = weightService.weeklyChange;
    final isGain = weeklyChange > 0;
    final isLoss = weeklyChange < 0;

    final changeColor = isGain
        ? AppColors.error
        : isLoss
        ? AppColors.secondary
        : AppColors.textSecondary;

    final changeIcon = isGain
        ? Icons.trending_up
        : isLoss
        ? Icons.trending_down
        : Icons.trending_flat;

    final weeklyText = !hasWeeklyChange
        ? '—'
        : '${weeklyChange > 0 ? '+' : ''}${weeklyChange.toStringAsFixed(1)} kg';

    final lastEntryDate = hasEntries
        ? entries.first.dateFormatted
        : 'Sin registros';

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Peso actual',
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: hasEntries
                        ? weightService.currentWeight.toStringAsFixed(1)
                        : '—',
                    style: AppTypography.displayLarge.copyWith(
                      fontSize: 64,
                      height: 1,
                    ),
                  ),
                  TextSpan(
                    text: hasEntries ? ' kg' : '',
                    style: AppTypography.headlineLarge.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(color: AppColors.outlineVariant),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'ÚLTIMOS 7 DÍAS',
                  value: weeklyText,
                  valueColor: changeColor,
                ),
              ),
              Expanded(
                child: _Metric(label: 'ÚLTIMO REGISTRO', value: lastEntryDate),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelCaps.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            color: valueColor ?? AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.selectedPeriod,
    required this.onPeriodChanged,
    required this.weightService,
  });

  final String selectedPeriod;
  final ValueChanged<String> onPeriodChanged;
  final WeightService weightService;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      height: 370,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Evolución de peso', style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.xxs),
          const Text(
            'Evolución de tus registros.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: WeightEvolutionChart(
              period: selectedPeriod,
              weightService: weightService,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final period in ['1S', '1M', '3M', '6M']) ...[
                Expanded(
                  child: _PeriodButton(
                    label: period,
                    selected: period == selectedPeriod,
                    onTap: () => onPeriodChanged(period),
                  ),
                ),
                if (period != '6M') const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.all(AppRadius.small),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: .18)
              : AppColors.surfaceHighest,
          borderRadius: BorderRadius.all(AppRadius.small),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTypography.labelCaps.copyWith(
              color: selected ? AppColors.primary : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentEntriesSection extends StatelessWidget {
  const _RecentEntriesSection({required this.weightService});

  final WeightService weightService;

  @override
  Widget build(BuildContext context) {
    final entries = weightService.entries.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Últimos registros', style: AppTypography.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        _SurfaceCard(
          child: entries.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Center(
                    child: Text(
                      'Todavía no tienes registros.',
                      style: AppTypography.bodySmall,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (int i = 0; i < entries.length; i++) ...[
                      _RecentEntryRow(entry: entries[i]),
                      if (i != entries.length - 1)
                        const Divider(
                          color: AppColors.outlineVariant,
                          height: AppSpacing.lg,
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _RecentEntryRow extends StatelessWidget {
  const _RecentEntryRow({required this.entry});

  final dynamic entry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            entry.dateFormatted,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          '${entry.weightKg.toStringAsFixed(1)} kg',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _LogWeightButton extends StatelessWidget {
  const _LogWeightButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.add),
        label: const Text('Registrar peso'),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child, this.height});

  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        border: Border.all(color: AppColors.surfaceHighest),
        borderRadius: AppRadius.card,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .08),
            blurRadius: 40,
          ),
        ],
      ),
      child: child,
    );
  }
}
