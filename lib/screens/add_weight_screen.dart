import 'package:flutter/material.dart';

import '../services/weight_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'history_screen.dart';

class AddWeightScreen extends StatefulWidget {
  const AddWeightScreen({
    required this.weightService,
    required this.onCancel,
    this.resetToken = 0,
    super.key,
  });

  final WeightService weightService;
  final VoidCallback onCancel;
  final int resetToken;

  @override
  State<AddWeightScreen> createState() => _AddWeightScreenState();
}

class _AddWeightScreenState extends State<AddWeightScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _weightController;
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  int _selectedSegment = 0;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: widget.weightService.currentWeight.toStringAsFixed(1),
    );
  }

  @override
  void didUpdateWidget(covariant AddWeightScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.resetToken != oldWidget.resetToken && _selectedSegment != 0) {
      setState(() => _selectedSegment = 0);
    }
  }

  static const _months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  @override
  void dispose() {
    _weightController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool get _isToday => DateUtils.isSameDay(_selectedDate, DateTime.now());

  String get _dateLabel {
    final date = _selectedDate;
    final prefix = _isToday ? 'Hoy, ' : '';
    return '$prefix${date.day} de ${_months[date.month - 1]}';
  }

  void _changeDate(int days) {
    final nextDate = _selectedDate.add(Duration(days: days));
    if (nextDate.isAfter(DateUtils.dateOnly(DateTime.now()))) return;
    setState(() => _selectedDate = nextDate);
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final weightKg = double.tryParse(
      _weightController.text.replaceAll(',', '.'),
    );

    if (weightKg == null) return;

    final note = _noteController.text.trim();

    widget.weightService.addEntry(
      weightKg: weightKg,
      date: _selectedDate,
      note: note.isEmpty ? null : note,
    );

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.background,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Peso de ${weightKg.toStringAsFixed(1)} kg guardado.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.background,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.primary,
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

    widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _Header(
            title: _selectedSegment == 0 ? 'Añadir peso' : 'Historial',
            onBack: widget.onCancel,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.mobileMargin,
              AppSpacing.sm,
              AppSpacing.mobileMargin,
              AppSpacing.xs,
            ),
            child: _SegmentedBar(
              selectedIndex: _selectedSegment,
              onChanged: (index) => setState(() => _selectedSegment = index),
            ),
          ),
          Expanded(
            child: _selectedSegment == 0
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.mobileMargin,
                      AppSpacing.sm,
                      AppSpacing.mobileMargin,
                      AppSpacing.lg,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          const Text(
                            'Registra tu peso para seguir tu evolución.',
                            style: AppTypography.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _WeightInput(controller: _weightController),
                          const SizedBox(height: AppSpacing.sm),
                          _DateSelector(
                            label: _dateLabel,
                            nextEnabled: !_isToday,
                            onPrevious: () => _changeDate(-1),
                            onNext: () => _changeDate(1),
                            onPickDate: _pickDate,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _NotesInput(controller: _noteController),
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _save,
                              icon: const Icon(Icons.add_task),
                              label: const Text('Guardar registro'),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                textStyle: AppTypography.titleMedium,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: widget.onCancel,
                            child: Text(
                              'Cancelar',
                              style: AppTypography.bodyLarge.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : HistoryScreen(
                    weightService: widget.weightService,
                    embedded: true,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back),
              color: AppColors.textSecondary,
            ),
          ),
          Text(title, style: AppTypography.titleMedium),
        ],
      ),
    );
  }
}

class _SegmentedBar extends StatelessWidget {
  const _SegmentedBar({required this.selectedIndex, required this.onChanged});

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: AppRadius.pill,
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: .35),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Añadir peso',
              selected: selectedIndex == 0,
              onTap: () => onChanged(0),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: 'Historial',
              selected: selectedIndex == 1,
              onTap: () => onChanged(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: AppRadius.pill,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? const Color(0xFF060060) : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _WeightInput extends StatelessWidget {
  const _WeightInput({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return _FormSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PESO',
            style: AppTypography.labelCaps.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: 205,
                child: TextFormField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  style: AppTypography.displayLarge.copyWith(
                    fontSize: 64,
                    height: 1,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  validator: (value) {
                    final weight = double.tryParse(
                      value?.replaceAll(',', '.') ?? '',
                    );
                    if (weight == null || weight <= 0) {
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
    );
  }
}

class _DateSelector extends StatelessWidget {
  const _DateSelector({
    required this.label,
    required this.nextEnabled,
    required this.onPrevious,
    required this.onNext,
    required this.onPickDate,
  });

  final String label;
  final bool nextEnabled;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return _FormSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs),
            child: Text(
              'FECHA',
              style: AppTypography.labelCaps.copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _RoundIconButton(icon: Icons.chevron_left, onPressed: onPrevious),
              TextButton.icon(
                onPressed: onPickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 20),
                label: Text(
                  label,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _RoundIconButton(
                icon: Icons.chevron_right,
                onPressed: nextEnabled ? onNext : null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Puedes añadir varios registros para el mismo día.',
            style: AppTypography.bodySmall.copyWith(fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _NotesInput extends StatelessWidget {
  const _NotesInput({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return _FormSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs),
            child: Text(
              'NOTA OPCIONAL',
              style: AppTypography.labelCaps.copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 60,
            child: TextField(
              controller: controller,
              expands: true,
              maxLines: null,
              textAlignVertical: TextAlignVertical.center,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                hintText: 'Ej. En vacaciones, después de entrenar...',
                hintStyle: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary.withValues(alpha: .55),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      style: IconButton.styleFrom(backgroundColor: AppColors.surfaceHigh),
      icon: Icon(icon),
    );
  }
}

class _FormSurface extends StatelessWidget {
  const _FormSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: .35),
        ),
        borderRadius: AppRadius.card,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .05),
            blurRadius: 40,
          ),
        ],
      ),
      child: child,
    );
  }
}
