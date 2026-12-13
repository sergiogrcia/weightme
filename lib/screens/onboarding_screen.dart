import 'package:flutter/material.dart';

import '../services/weight_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    required this.weightService,
    super.key,
  });

  final WeightService weightService;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final weightKg = double.tryParse(
      _weightController.text.trim().replaceAll(',', '.'),
    );
    if (weightKg == null || weightKg <= 0) return;

    setState(() => _isSaving = true);

    await widget.weightService.addEntry(
      weightKg: weightKg,
      date: DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.mobileMargin),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.show_chart_rounded,
                      color: AppColors.primary,
                      size: 48,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Text(
                      'Bienvenido a WeightMe',
                      style: AppTypography.headlineLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'Introduce tu peso actual para crear tu primera entrada.',
                      style: AppTypography.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.card,
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(alpha: .35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PESO ACTUAL',
                            style: AppTypography.labelCaps.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              SizedBox(
                                width: 180,
                                child: TextFormField(
                                  controller: _weightController,
                                  autofocus: true,
                                  keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  textAlign: TextAlign.center,
                                  style: AppTypography.displayLarge.copyWith(
                                    fontSize: 56,
                                    height: 1,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    filled: false,
                                    border: InputBorder.none,
                                    hintText: '70.0',
                                    hintStyle: AppTypography.displayLarge.copyWith(
                                      fontSize: 56,
                                      height: 1,
                                      color: AppColors.textSecondary.withValues(alpha: .35),
                                    ),
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  validator: (value) {
                                    final weight = double.tryParse(
                                      value?.trim().replaceAll(',', '.') ?? '',
                                    );
                                    if (weight == null || weight <= 0 || weight > 500) {
                                      return 'Introduce un peso válido';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                                child: Text(
                                  ' kg',
                                  style: AppTypography.titleMedium.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _isSaving ? null : _submit,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          textStyle: AppTypography.titleMedium,
                        ),
                        child: Text(_isSaving ? 'Guardando...' : 'Comenzar'),
                      ),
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
