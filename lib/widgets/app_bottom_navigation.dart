import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    required this.currentIndex,
    required this.onDestinationSelected,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: 72,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.outlineVariant)),
          borderRadius: BorderRadius.vertical(top: AppRadius.large),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _NavigationIcon(
              icon: Icons.home_rounded,
              selected: currentIndex == 0,
              onPressed: () => onDestinationSelected(0),
            ),
            _AddNavigationIcon(
              selected: currentIndex == 1,
              onPressed: () => onDestinationSelected(1),
            ),
            _NavigationIcon(
              icon: Icons.person_outline_rounded,
              selected: currentIndex == 2,
              onPressed: () => onDestinationSelected(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddNavigationIcon extends StatelessWidget {
  const _AddNavigationIcon({required this.selected, required this.onPressed});

  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const double circleSize = 50;

    return InkWell(
      onTap: onPressed,
      borderRadius: AppRadius.pill,
      child: SizedBox(
        width: 60,
        height: 60,
        child: Center(
          child: Container(
            width: circleSize,
            height: circleSize,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(
                    alpha: selected ? .5 : .25,
                  ),
                  blurRadius: selected ? 12 : 6,
                  spreadRadius: selected ? 1 : 0,
                ),
              ],
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Color(0xFF060060),
              size: 32,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationIcon extends StatelessWidget {
  const _NavigationIcon({
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      style: IconButton.styleFrom(
        foregroundColor: selected ? AppColors.primary : AppColors.textSecondary,
        backgroundColor: Colors.transparent,
        fixedSize: const Size(52, 52),
      ),
      icon: Icon(icon, size: 29),
    );
  }
}
