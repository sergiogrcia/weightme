import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import '../services/weight_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_bottom_navigation.dart';
import 'add_weight_screen.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';
import 'profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  int _addVisitToken = 0;
  Timer? _midnightTimer;
  final _weightService = WeightService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightCheck();

    _weightService.addListener(_onInitializationComplete);

    if (_weightService.isInitialized) {
      _onInitializationComplete();
    }
  }

  void _scheduleMidnightCheck() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    final delay = nextMidnight.difference(now);

    _midnightTimer = Timer(delay, () {
      _weightService.checkMissingPastDays();
      _scheduleMidnightCheck();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _weightService.checkMissingPastDays();
      _scheduleMidnightCheck();
    }
  }

  void _onInitializationComplete() {
    if (_weightService.isInitialized) {
      _weightService.removeListener(_onInitializationComplete);
      FlutterNativeSplash.remove();
    }
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _weightService.removeListener(_onInitializationComplete);
    _weightService.dispose();
    super.dispose();
  }

  void _selectDestination(int index) {
    if (index >= 0 && index <= 2) {
      setState(() {
        _currentIndex = index;
        if (index == 1) {
          _addVisitToken++;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _weightService,
      builder: (context, child) {
        if (!_weightService.isInitialized) {
          return const Scaffold(backgroundColor: AppColors.background);
        }

        if (_weightService.entries.isEmpty) {
          return OnboardingScreen(weightService: _weightService);
        }

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: [
              HomeScreen(
                weightService: _weightService,
                onAddWeight: () => _selectDestination(1),
              ),
              AddWeightScreen(
                weightService: _weightService,
                resetToken: _addVisitToken,
                onCancel: () => _selectDestination(0),
              ),
              ProfileScreen(weightService: _weightService),
            ],
          ),
          bottomNavigationBar: AppBottomNavigation(
            currentIndex: _currentIndex,
            onDestinationSelected: _selectDestination,
          ),
        );
      },
    );
  }
}
