import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_motion.dart';

abstract final class AppTheme {
  static const charcoal = Color(0xFF171717);
  static const charcoalSoft = Color(0xFF25282C);
  static const primary = Color(0xFFF47721);
  static const primaryDeep = Color(0xFFC9510E);
  static const secondary = Color(0xFFF47721);
  static const offWhite = Color(0xFFF5F3EF);
  static const softGray = Color(0xFFA5A5A5);
  static const mint = Color(0xFFFFE5D2);
  static const sand = Color(0xFFF5F3EF);
  static const ink = Color(0xFF171717);
  static const lightBackground = offWhite;
  static const darkBackground = Color(0xFF101214);
  static const darkSurface = Color(0xFF1A1D21);
  static const darkSurfaceRaised = Color(0xFF24282D);
  static const darkText = Color(0xFFF4F1EC);
  static const darkMutedText = Color(0xFFB8B6B1);
  static const darkGlassBorder = Color(0xFF51463F);
  static const lightGlassSurface = Color(0xFFFFFEFC);
  static const lightGlassBorder = Color(0xFFE8D9CB);

  static Color softAccent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF39291F)
          : mint;

  static Color softAccentForeground(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFFFD3B2)
          : charcoal;

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final seededScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      primary: isDark ? const Color(0xFFFFA15F) : primaryDeep,
      secondary: isDark ? const Color(0xFFFFB77F) : primary,
      surface: isDark ? darkSurface : lightGlassSurface,
      error: const Color(0xFFD94F45),
    );
    final scheme = isDark
        ? seededScheme.copyWith(
            primary: const Color(0xFFFFA36B),
            onPrimary: const Color(0xFF24150D),
            secondary: const Color(0xFFFFC18E),
            onSecondary: const Color(0xFF29180D),
            surface: darkSurface,
            onSurface: darkText,
            onSurfaceVariant: darkMutedText,
            surfaceContainerLowest: darkBackground,
            surfaceContainerLow: const Color(0xFF171A1D),
            surfaceContainer: darkSurface,
            surfaceContainerHigh: darkSurfaceRaised,
            surfaceContainerHighest: const Color(0xFF2D3136),
            outline: const Color(0xFF514C48),
            outlineVariant: const Color(0xFF373A3E),
          )
        : seededScheme.copyWith(
            primary: primaryDeep,
            secondary: primary,
            surface: lightGlassSurface,
            onSurface: const Color(0xFF252321),
            onSurfaceVariant: const Color(0xFF716B65),
            surfaceContainerLowest: const Color(0xFFFFFEFC),
            surfaceContainerLow: const Color(0xFFFBF7F2),
            surfaceContainer: const Color(0xFFF8F3ED),
            surfaceContainerHigh: const Color(0xFFF3ECE4),
            surfaceContainerHighest: const Color(0xFFEFE7DE),
            outline: const Color(0xFFD9C9BA),
            outlineVariant: const Color(0xFFE9DED4),
          );
    final outline =
        isDark ? darkGlassBorder.withValues(alpha: 0.72) : lightGlassBorder;
    final textTheme =
        (isDark ? ThemeData.dark() : ThemeData.light()).textTheme.apply(
              fontFamily: GoogleFonts.manrope().fontFamily,
              bodyColor: scheme.onSurface,
              displayColor: scheme.onSurface,
            );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      // Lets the shared ambient canvas show through on every regular page.
      scaffoldBackgroundColor: Colors.transparent,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _BuyoraPageTransitionsBuilder(),
          TargetPlatform.iOS: _BuyoraPageTransitionsBuilder(),
          TargetPlatform.linux: _BuyoraPageTransitionsBuilder(),
          TargetPlatform.macOS: _BuyoraPageTransitionsBuilder(),
          TargetPlatform.windows: _BuyoraPageTransitionsBuilder(),
        },
      ),
      textTheme: textTheme.copyWith(
        headlineLarge: textTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -1.4,
        ),
        headlineMedium: textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -1.0,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.45,
        ),
        titleMedium: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: (isDark ? darkBackground : lightBackground)
            .withValues(alpha: isDark ? 0.72 : 0.72),
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        toolbarHeight: 68,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface.withValues(alpha: isDark ? 0.68 : 0.7),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: isDark
            ? Colors.transparent
            : const Color(0xFFB76B3D).withValues(alpha: 0.09),
        margin: const EdgeInsets.all(2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
              color: isDark
                  ? outline.withValues(alpha: 0.72)
                  : lightGlassBorder.withValues(alpha: 0.9)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? darkSurfaceRaised.withValues(alpha: 0.76)
            : Colors.white.withValues(alpha: 0.68),
        hintStyle:
            TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.8)),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 17, vertical: 17),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          backgroundColor: primary,
          foregroundColor: charcoal,
          disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.12),
          disabledForegroundColor: scheme.onSurfaceVariant,
          elevation: 0,
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.3)),
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 78,
        backgroundColor: scheme.surface.withValues(alpha: isDark ? 0.68 : 0.72),
        elevation: 0,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.2 : 0.13),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => textTheme.labelSmall?.copyWith(
                  fontWeight: states.contains(WidgetState.selected)
                      ? FontWeight.w800
                      : FontWeight.w500,
                  color: states.contains(WidgetState.selected)
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              size: 21,
              color: states.contains(WidgetState.selected)
                  ? scheme.primary
                  : scheme.onSurfaceVariant,
            )),
      ),
      chipTheme: ChipThemeData(
        backgroundColor:
            isDark ? darkSurface : Colors.white.withValues(alpha: 0.7),
        selectedColor: scheme.primary.withValues(alpha: 0.14),
        side: BorderSide(color: outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        labelStyle:
            textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface.withValues(alpha: isDark ? 0.94 : 0.9),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: textTheme.titleLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface.withValues(alpha: isDark ? 0.94 : 0.9),
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? charcoalSoft : charcoal,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      ),
      dividerTheme: DividerThemeData(color: outline, thickness: 1, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primary.withValues(alpha: 0.12),
        circularTrackColor: scheme.primary.withValues(alpha: 0.12),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: charcoal,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class _BuyoraPageTransitionsBuilder extends PageTransitionsBuilder {
  const _BuyoraPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion || route.isFirst) return child;
    final motion = CurvedAnimation(
      parent: animation,
      curve: AppMotion.easing,
      reverseCurve: AppMotion.reverseEasing,
    );
    return FadeTransition(
      opacity: motion,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.035), end: Offset.zero)
            .animate(motion),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1).animate(motion),
          child: child,
        ),
      ),
    );
  }
}
