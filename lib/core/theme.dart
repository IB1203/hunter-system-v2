import 'package:flutter/material.dart';

import 'motion.dart';

/// The Hunter System palette. Deep-water navy, a cold "mana" blue for the
/// System's own voice, violet for rank, and gold reserved for rewards.
class Hx {
  const Hx._();

  static const Color abyss = Color(0xFF150D0A);
  static const Color panel = Color(0xFF2B1B14);
  static const Color panelHigh = Color(0xFF3C281D);
  static const Color line = Color(0xFF5B4336);
  static const Color mana = Color(0xFFFFA06B);
  static const Color violet = Color(0xFFE8A9A0);
  static const Color gold = Color(0xFFF2C46E);
  static const Color vital = Color(0xFF9CD9B0);
  static const Color alert = Color(0xFFFF7C6E);
  static const Color text = Color(0xFFFFF5EE);
  static const Color textDim = Color(0xFFD0B9AA);

  static const String display = 'Rajdhani';

  /// The cut-corner outline every System window uses.
  /// Frosted-glass rounded shape with a thin light edge.
  static RoundedRectangleBorder round({Color? side, double radius = 20, double width = 1}) =>
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: side == null ? BorderSide.none : BorderSide(color: side, width: width),
      );

  /// The light edge of a glass pane.
  static Color get glassEdge => Colors.white.withValues(alpha: 0.30);

  static BeveledRectangleBorder cut({Color? side, double corner = 10, double width = 1}) =>
      BeveledRectangleBorder(
        borderRadius: BorderRadius.circular(corner),
        side: side == null ? BorderSide.none : BorderSide(color: side, width: width),
      );
}

ThemeData buildHunterTheme() {
  const scheme = ColorScheme.dark(
    primary: Hx.mana,
    onPrimary: Color(0xFF2A140A),
    secondary: Hx.violet,
    onSecondary: Color(0xFF2A140A),
    tertiary: Hx.gold,
    error: Hx.alert,
    surface: Hx.panel,
    onSurface: Hx.text,
    outline: Hx.line,
  );

  TextStyle display(double size, FontWeight weight, {double spacing = 0, double? height}) =>
      TextStyle(
        fontFamily: Hx.display,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: spacing,
        height: height,
        color: Hx.text,
      );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    // No Material 3 elevation tint: it washes dark surfaces toward grey.
    colorScheme: scheme.copyWith(surfaceTint: Colors.transparent),
    // Transparent so the glass backdrop in app.dart shows through every screen.
    scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: HunterPageTransitions(),
      TargetPlatform.iOS: HunterPageTransitions(),
      TargetPlatform.macOS: HunterPageTransitions(),
      TargetPlatform.windows: HunterPageTransitions(),
      TargetPlatform.linux: HunterPageTransitions(),
    }),
    splashFactory: InkRipple.splashFactory,
  );

  return base.copyWith(
    textTheme: base.textTheme
        .copyWith(
          displaySmall: display(40, FontWeight.w700, height: 1.0),
          headlineMedium: display(30, FontWeight.w700, height: 1.05),
          headlineSmall: display(24, FontWeight.w700, height: 1.1),
          titleLarge: display(21, FontWeight.w600, spacing: 0.2),
          titleMedium: display(18, FontWeight.w600, spacing: 0.2),
          titleSmall: display(15, FontWeight.w600, spacing: 0.4),
          labelLarge: display(16, FontWeight.w700, spacing: 0.6),
          labelMedium: display(14, FontWeight.w600, spacing: 0.4),
          labelSmall: display(13, FontWeight.w600, spacing: 0.4),
        )
        .apply(bodyColor: Hx.text, displayColor: Hx.text),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: display(22, FontWeight.w700, spacing: 0.4),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Hx.mana.withValues(alpha: 0.16),
      indicatorShape: Hx.round(radius: 14),
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => display(13, FontWeight.w600, spacing: 0.4).copyWith(
          color: states.contains(WidgetState.selected) ? Hx.mana : Hx.textDim,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? Hx.mana : Hx.textDim,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        // Cream pill with dark text, like the reference's white buttons.
        backgroundColor: const Color(0xFFFFF1E4),
        foregroundColor: const Color(0xFF2A140A),
        disabledBackgroundColor: Colors.white.withValues(alpha: 0.08),
        disabledForegroundColor: Hx.textDim,
        minimumSize: const Size(64, 52),
        shape: Hx.round(radius: 26),
        textStyle: display(18, FontWeight.w700, spacing: 0.8),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Hx.text,
        backgroundColor: Colors.white.withValues(alpha: 0.09),
        minimumSize: const Size(64, 48),
        side: BorderSide(color: Hx.glassEdge),
        shape: Hx.round(radius: 20),
        textStyle: display(16, FontWeight.w700, spacing: 0.6),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Hx.mana,
        textStyle: display(16, FontWeight.w700, spacing: 0.4),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white.withValues(alpha: 0.09),
      selectedColor: Hx.mana.withValues(alpha: 0.34),
      checkmarkColor: Hx.text,
      side: BorderSide(color: Hx.glassEdge),
      shape: Hx.round(radius: 22),
      labelStyle: display(15, FontWeight.w600, spacing: 0.3),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.09),
      hintStyle: const TextStyle(color: Hx.textDim),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Hx.glassEdge),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Hx.glassEdge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Hx.mana, width: 1.5),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Hx.panel.withValues(alpha: 0.86),
      surfaceTintColor: Colors.transparent,
      shape: Hx.round(radius: 26, side: Hx.glassEdge),
      showDragHandle: true,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Hx.panel.withValues(alpha: 0.90),
      surfaceTintColor: Colors.transparent,
      shape: Hx.round(radius: 24, side: Hx.glassEdge),
      titleTextStyle: display(22, FontWeight.w700),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Hx.panelHigh,
      contentTextStyle: display(16, FontWeight.w600).copyWith(color: Hx.text),
      behavior: SnackBarBehavior.floating,
      shape: Hx.round(radius: 16, side: Hx.glassEdge),
    ),
    dividerTheme: DividerThemeData(
      color: Colors.white.withValues(alpha: 0.10),
      thickness: 1,
      space: 1,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Hx.mana : Hx.textDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? Hx.mana.withValues(alpha: 0.3)
            : Hx.panelHigh,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Hx.mana,
      linearTrackColor: Hx.panelHigh,
    ),
  );
}
