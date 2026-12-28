import 'package:flutter/material.dart';
import 'adika_colors.dart';

ThemeData adikaTheme(bool dark) {
  final primary = dark ? AdikaColors.darkTeal : AdikaColors.brandTealDark;
  final card = dark ? AdikaColors.darkCard : Colors.white;
  final ink = dark ? AdikaColors.darkText : AdikaColors.textPrimary;
  final muted = dark ? Colors.blueGrey.shade100 : Colors.blueGrey.shade700;
  final border = dark ? Colors.blueGrey.shade600 : AdikaColors.borderSubtle;
  final colors =
      ColorScheme.fromSeed(
        seedColor: AdikaColors.brandTeal,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: primary,
        onPrimary: dark ? AdikaColors.darkBg : Colors.white,
        surface: card,
        onSurface: ink,
        onSurfaceVariant: muted,
        outlineVariant: border,
        primaryContainer: dark
            ? AdikaColors.brandNavyLight
            : AdikaColors.brandMintSurface,
        error: dark ? Colors.red.shade200 : Colors.red.shade800,
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  TextStyle style(double size, [FontWeight weight = FontWeight.w400]) =>
      TextStyle(fontSize: size, fontWeight: weight, color: ink, height: 1.45);
  const bold = FontWeight.w600;
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Plus Jakarta Sans',
    colorScheme: colors,
    extensions: [StatusColorScheme(dark)],
    scaffoldBackgroundColor: dark ? AdikaColors.darkBg : AdikaColors.surfaceBg,
    dividerColor: border,
    textTheme: TextTheme(
      headlineSmall: style(22, bold),
      titleMedium: style(16, bold),
      titleSmall: style(14, bold),
      bodyMedium: style(14),
      bodySmall: style(12).copyWith(color: muted),
      labelMedium: style(12, FontWeight.w500),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AdikaColors.brandNavy,
      foregroundColor: Colors.white,
      centerTitle: false,
      titleTextStyle: style(
        16,
        bold,
      ).copyWith(color: Colors.white, fontFamily: 'Plus Jakarta Sans'),
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.outline),
      ),
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: shape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card,
      indicatorColor: colors.primaryContainer,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? primary : muted,
        ),
      ),
      height: 76,
      elevation: 0,
    ),
  );
}
