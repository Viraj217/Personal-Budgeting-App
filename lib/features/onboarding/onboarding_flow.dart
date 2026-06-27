import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../providers/hive_providers.dart';
import '../../models/budget.dart';

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});
  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final _pageController = PageController();
  int _currentPage = 0;

  final _nameController = TextEditingController();
  String? _nameError;

  final Map<String, TextEditingController> _budgetControllers = {};

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    for (final c in _budgetControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _next() {
    if (_currentPage == 1) {
      if (_nameController.text.trim().isEmpty) {
        setState(() => _nameError = 'Please enter your name');
        return;
      }
      setState(() => _nameError = null);
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (i) => setState(() => _currentPage = i),
        children: [
          _WelcomePage(onNext: _next),
          _NamePage(
            controller: _nameController,
            error: _nameError,
            onNext: _next,
          ),
          _BudgetsPage(
            budgetControllers: _budgetControllers,
            onSkip: _next,
            onSave: (budgets) async {
              final now = DateTime.now();
              final box = Hive.box<Budget>('budgets');
              const uuid = Uuid();
              for (final entry in budgets.entries) {
                if (entry.value > 0) {
                  final b = Budget()
                    ..id          = uuid.v4()
                    ..categoryId  = entry.key
                    ..limitAmount = entry.value
                    ..month       = now.month
                    ..year        = now.year
                    ..isRollover  = false;
                  await box.put(b.id, b);
                }
              }
              _next();
            },
          ),
          _AllSetPage(
            name: _nameController.text.trim(),
            onStart: () async {
              await setUserName(_nameController.text.trim());
              await setOnboardingDone(true);
              if (context.mounted) context.go('/home/dashboard');
            },
          ),
        ],
      ),
    );
  }
}

// ── Page 1: Welcome ──────────────────────────────────────────────

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onNext});
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF311042)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Text('💰', style: TextStyle(fontSize: 64)),
              ).animate().fadeIn(duration: 600.ms).scale(begin: const Offset(0.6, 0.6)),
              const SizedBox(height: 36),
              const Text(
                'Personal Cash Budgeting',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  height: 1.1,
                ),
              ).animate().fadeIn(delay: 200.ms, duration: 600.ms).slideY(begin: 0.2),
              const SizedBox(height: 16),
              Text(
                'Every rupee accounted for.\nOffline, private, and lightning fast.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                ),
              ).animate().fadeIn(delay: 400.ms, duration: 600.ms),
              const SizedBox(height: 60),
              AppButton(
                label: 'Get Started →',
                style: AppButtonStyle.gradient,
                onPressed: onNext,
              ).animate().fadeIn(delay: 600.ms, duration: 600.ms).slideY(begin: 0.3),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Page 2: Your Name ──────────────────────────────────────────────

class _NamePage extends StatelessWidget {
  const _NamePage({required this.controller, required this.error, required this.onNext});
  final TextEditingController controller;
  final String? error;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Text(
                'What should we\ncall you?',
                style: Theme.of(context).textTheme.displayLarge,
              ).animate().fadeIn().slideY(begin: 0.2),
              const SizedBox(height: 12),
              Text(
                'This will personalize your dashboard greetings.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.secondaryText,
                ),
              ).animate().fadeIn(delay: 100.ms),
              const SizedBox(height: 48),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                style: Theme.of(context).textTheme.headlineMedium,
                decoration: InputDecoration(
                  hintText: 'Your display name',
                  errorText: error,
                ),
                onSubmitted: (_) => onNext(),
              ).animate().fadeIn(delay: 200.ms),
              const Spacer(),
              AppButton(label: 'Continue →', style: AppButtonStyle.gradient, onPressed: onNext),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Page 3: Budgets ──────────────────────────────────────────────

class _BudgetsPage extends ConsumerWidget {
  const _BudgetsPage({
    required this.budgetControllers,
    required this.onSkip,
    required this.onSave,
  });
  final Map<String, TextEditingController> budgetControllers;
  final VoidCallback onSkip;
  final Future<void> Function(Map<String, double>) onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catsAsync = ref.watch(categoriesProvider);

    return Scaffold(
      body: SafeArea(
        child: catsAsync.when(
          data: (cats) {
            final expenseCats = cats.where((c) => c.type == 'expense' || c.type == 'both').toList();

            for (final cat in expenseCats) {
              budgetControllers.putIfAbsent(cat.id, () => TextEditingController());
            }

            double total = 0;
            for (final c in budgetControllers.values) {
              total += double.tryParse(c.text) ?? 0;
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      Text('Set monthly limits', style: Theme.of(context).textTheme.displayMedium),
                      const SizedBox(height: 8),
                      Text(
                        'Optional initial setup. You can adjust these anytime in Budgets.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: expenseCats.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final cat = expenseCats[i];
                      final ctrl = budgetControllers[cat.id]!;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Text(cat.emoji, style: const TextStyle(fontSize: 26)),
                          title: Text(cat.name, style: Theme.of(context).textTheme.titleMedium),
                          trailing: SizedBox(
                            width: 120,
                            child: TextField(
                              controller: ctrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(prefixText: '₹ '),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      if (total > 0)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Text(
                            'Total Monthly Budget: ₹${total.toStringAsFixed(0)}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Skip',
                              style: AppButtonStyle.secondary,
                              onPressed: onSkip,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppButton(
                              label: 'Save & Continue',
                              style: AppButtonStyle.gradient,
                              onPressed: () {
                                final budgets = <String, double>{};
                                for (final e in budgetControllers.entries) {
                                  budgets[e.key] = double.tryParse(e.value.text) ?? 0;
                                }
                                onSave(budgets);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const Center(child: Text('Error loading categories')),
        ),
      ),
    );
  }
}

// ── Page 4: All Set ──────────────────────────────────────────────

class _AllSetPage extends StatefulWidget {
  const _AllSetPage({required this.name, required this.onStart});
  final String name;
  final VoidCallback onStart;

  @override
  State<_AllSetPage> createState() => _AllSetPageState();
}

class _AllSetPageState extends State<_AllSetPage> {
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 3));
    WidgetsBinding.instance.addPostFrameCallback((_) => _confetti.play());
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.accentGreen.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Text('🎉', style: TextStyle(fontSize: 72)),
                  ).animate().scale(begin: const Offset(0, 0), duration: 500.ms, curve: Curves.elasticOut),
                  const SizedBox(height: 36),
                  Text(
                    "You're all set,\n${widget.name.isNotEmpty ? widget.name : 'friend'}!",
                    style: Theme.of(context).textTheme.displayMedium,
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(delay: 300.ms),
                  const SizedBox(height: 16),
                  Text(
                    'Your offline cash ledger is ready. Take full control of your personal finances.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.secondaryText),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(delay: 500.ms),
                  const SizedBox(height: 60),
                  AppButton(
                    label: 'Launch Dashboard →',
                    style: AppButtonStyle.gradient,
                    onPressed: widget.onStart,
                  ).animate().fadeIn(delay: 700.ms).slideY(begin: 0.3),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirection: pi / 2,
              emissionFrequency: 0.05,
              numberOfParticles: 25,
              gravity: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
