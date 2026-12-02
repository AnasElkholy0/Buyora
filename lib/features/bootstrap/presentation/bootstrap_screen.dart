import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/providers/theme_provider.dart';

class BootstrapScreen extends StatefulWidget {
  const BootstrapScreen({super.key});

  @override
  State<BootstrapScreen> createState() => _BootstrapScreenState();
}

class _BootstrapScreenState extends State<BootstrapScreen> {
  static const _pages = [
    _OnboardingContent(
      eyebrow: 'CURATED FOR YOU',
      title: 'Find your next\nfavorite thing.',
      description:
          'Explore thoughtful finds across the categories you love, all in one place.',
      icon: Icons.auto_awesome_rounded,
      accent: AppTheme.primary,
      badge: 'A little something for everyone',
    ),
    _OnboardingContent(
      eyebrow: 'SHOP WITHOUT THE FUSS',
      title: 'Good choices.\nEasy checkout.',
      description:
          'Save your favorites, keep your cart close, and place your order in a few taps.',
      icon: Icons.shopping_bag_rounded,
      accent: AppTheme.secondary,
      badge: 'Your cart, ready when you are',
    ),
    _OnboardingContent(
      eyebrow: 'MADE FOR EVERY DAY',
      title: 'The things you love,\ncloser than ever.',
      description:
          'A smoother way to discover, shop, and keep track of every order.',
      icon: Icons.local_shipping_rounded,
      accent: AppTheme.softGray,
      badge: 'From discovery to delivery',
    ),
  ];

  final _controller = PageController();
  int _activePage = 0;
  bool _isFinishing = false;
  bool _isCheckingOnboarding = true;
  bool _showBrandIntro = false;
  bool _onboardingCompleted = false;

  @override
  void initState() {
    super.initState();
    _resolveOnboarding();
  }

  Future<void> _resolveOnboarding() async {
    var completed = false;
    var introCompleted = false;
    try {
      final preferences = SharedPreferencesAsync();
      completed = await preferences.getBool('buyora.onboarding_complete') ?? false;
      introCompleted =
          await preferences.getBool('buyora.brand_intro_complete') ?? false;
    } catch (_) {
      // If local preferences are unavailable, continue with the first-run flow.
    }
    if (!mounted) return;
    _onboardingCompleted = completed;
    if (!introCompleted) {
      setState(() {
        _showBrandIntro = true;
        _isCheckingOnboarding = false;
      });
      return;
    }
    if (_onboardingCompleted) {
      context.go(AppRoutes.customer);
      return;
    }
    setState(() => _isCheckingOnboarding = false);
  }

  Future<void> _finishBrandIntro() async {
    try {
      await SharedPreferencesAsync().setBool('buyora.brand_intro_complete', true);
    } catch (_) {
      // Navigation should still work if the intro flag cannot be saved.
    }
    if (!mounted) return;
    if (_onboardingCompleted) {
      context.go(AppRoutes.customer);
    } else {
      setState(() => _showBrandIntro = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    try {
      await SharedPreferencesAsync().setBool('buyora.onboarding_complete', true);
    } catch (_) {
      // Continue into the store even if onboarding state cannot be persisted.
    }
    if (!mounted) return;
    context.go(AppRoutes.customer);
  }

  void _nextPage() {
    if (_activePage == _pages.length - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: AppMotion.route,
      curve: AppMotion.easing,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingOnboarding) {
      return const _BrandIntroLoading();
    }
    if (_showBrandIntro) {
      return _BrandIntro(onComplete: _finishBrandIntro);
    }
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: Row(
                children: [
                  const BrandMark(size: 42),
                  const SizedBox(width: 10),
                  Text(
                    AppConstants.appName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: isDark
                        ? 'Switch to light theme'
                        : 'Switch to dark theme',
                    onPressed: () => context.read<ThemeProvider>().setThemeMode(
                          isDark ? ThemeMode.light : ThemeMode.dark,
                        ),
                    icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(onPressed: _finish, child: const Text('Skip')),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (page) => setState(() => _activePage = page),
                itemBuilder: (context, index) => _OnboardingPage(
                  content: _pages[index],
                  page: index,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 26),
              child: Row(
                children: [
                  Row(
                    children: List.generate(
                      _pages.length,
                      (index) => AnimatedContainer(
                        duration: AppMotion.quick,
                        margin: const EdgeInsets.only(right: 6),
                        width: index == _activePage ? 24 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: index == _activePage
                              ? AppTheme.primary
                              : colors.outlineVariant,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _isFinishing ? null : _nextPage,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_activePage == _pages.length - 1
                            ? 'Get started'
                            : 'Continue'),
                        const SizedBox(width: 10),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandIntroLoading extends StatelessWidget {
  const _BrandIntroLoading();

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppTheme.charcoal,
        body: Center(child: BrandMark(size: 86, glow: true)),
      );
}

class _BrandIntro extends StatefulWidget {
  const _BrandIntro({required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<_BrandIntro> createState() => _BrandIntroState();
}

class _BrandIntroState extends State<_BrandIntro>
    with SingleTickerProviderStateMixin {
  bool _didComplete = false;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.brandIntro,
  )..forward().whenComplete(_complete);

  void _complete() {
    if (!mounted || _didComplete) return;
    _didComplete = true;
    widget.onComplete();
  }

  void _skip() {
    _controller.stop();
    _complete();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logoReveal = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.08, 0.52, curve: AppMotion.reveal),
    );
    final wordReveal = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.48, 0.72, curve: AppMotion.easing),
    );
    final taglineReveal = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.66, 0.9, curve: Curves.easeOut),
    );
    return Scaffold(
      backgroundColor: AppTheme.charcoal,
      body: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: -MediaQuery.sizeOf(context).width * 0.5,
            right: -MediaQuery.sizeOf(context).width * 0.35,
            child: Container(
              width: MediaQuery.sizeOf(context).width,
              height: MediaQuery.sizeOf(context).width,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.primary.withValues(alpha: 0.19),
                    AppTheme.primary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 250,
                      height: 240,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.scale(
                            scale: 0.65 + logoReveal.value * 0.55,
                            child: Container(
                              width: 210,
                              height: 210,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.primary.withValues(
                                    alpha: 0.2 + logoReveal.value * 0.45,
                                  ),
                                  width: 1.2,
                                ),
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(0, 24 * (1 - logoReveal.value)),
                            child: Transform.rotate(
                              angle: -0.07 * (1 - logoReveal.value),
                              child: Transform.scale(
                                scale: 0.55 + logoReveal.value * 0.45,
                                child: Opacity(
                                  opacity: logoReveal.value.clamp(0, 1).toDouble(),
                                  child: const BrandMark(size: 138, glow: true),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 8,
                            bottom: 24 + 22 * logoReveal.value,
                            child: Opacity(
                              opacity: (logoReveal.value * 1.3)
                                  .clamp(0, 1)
                                  .toDouble(),
                              child: const Icon(Icons.local_shipping_outlined,
                                  color: AppTheme.softGray, size: 25),
                            ),
                          ),
                          Positioned(
                            right: 7,
                            top: 18 + 12 * (1 - logoReveal.value),
                            child: Opacity(
                              opacity: (logoReveal.value * 1.5)
                                  .clamp(0, 1)
                                  .toDouble(),
                              child: const Icon(Icons.shopping_bag_outlined,
                                  color: AppTheme.primary, size: 27),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Opacity(
                      opacity: wordReveal.value.clamp(0, 1).toDouble(),
                      child: Transform.translate(
                        offset: Offset(0, 14 * (1 - wordReveal.value)),
                        child: const Text(
                          'BUYORA',
                          style: TextStyle(
                            color: AppTheme.offWhite,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 8,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Opacity(
                      opacity: taglineReveal.value.clamp(0, 1).toDouble(),
                      child: const Text(
                        'SHOP SMARTER. LIVE BETTER.',
                        style: TextStyle(
                          color: AppTheme.softGray,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: SafeArea(
              child: TextButton(
              onPressed: _skip,
                style: TextButton.styleFrom(foregroundColor: AppTheme.softGray),
                child: const Text('Skip'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.content, required this.page});

  final _OnboardingContent content;
  final int page;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 580;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: compact ? 8 : 18),
              _Illustration(content: content, page: page),
              SizedBox(height: compact ? 26 : 38),
              Text(
                content.eyebrow,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: content.accent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                content.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      height: 1.12,
                      letterSpacing: -1.3,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Text(
                  content.description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.6,
                        color: colors.onSurfaceVariant,
                      ),
                ),
              ),
              SizedBox(height: compact ? 12 : 24),
            ],
          ),
        );
      },
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.content, required this.page});

  final _OnboardingContent content;
  final int page;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 280,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 230,
            height: 230,
            decoration: BoxDecoration(
              color: content.accent.withValues(alpha: 0.09),
              shape: BoxShape.circle,
            ),
          ),
          Transform.rotate(
            angle: page == 1 ? -0.09 : 0.08,
            child: Container(
              width: 168,
              height: 192,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(34),
                border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.45)),
                boxShadow: [
                  BoxShadow(
                    color: content.accent.withValues(alpha: 0.14),
                    blurRadius: 42,
                    offset: const Offset(0, 22),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: content.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Icon(content.icon, size: 48, color: content.accent),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: 92,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 60,
                    height: 7,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 16,
            right: 12,
            child: _FloatingBadge(
              icon: page == 2 ? Icons.check_circle : Icons.favorite_rounded,
              color: page == 2 ? AppTheme.softGray : content.accent,
            ),
          ),
          Positioned(
            bottom: 12,
            left: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.4)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_rounded, color: content.accent, size: 16),
                  const SizedBox(width: 7),
                  Text(
                    content.badge,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingBadge extends StatelessWidget {
  const _FloatingBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: 23),
      );
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => BrandMark(size: size);
}

class _OnboardingContent {
  const _OnboardingContent({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.badge,
  });

  final String eyebrow;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final String badge;
}
