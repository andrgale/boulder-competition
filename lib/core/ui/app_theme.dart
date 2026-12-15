import 'package:flutter/material.dart';

/// Colore principale dell'app.
const kBrandColor = Color(0xFF2878B5);

/// Temi chiaro e scuro dell'app di gestione.
abstract final class AdminTheme {
  static const _lightBackground = Color(0xFFEFF6FC);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: kBrandColor,
      surface: _lightBackground,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _lightBackground,
      cardTheme: const CardThemeData(color: Colors.white),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _lightBackground,
        indicatorColor: colorScheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: _lightBackground,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: kBrandColor,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      cardTheme: CardThemeData(color: colorScheme.surfaceContainer),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}

/// Temi chiaro e scuro dell'app soci (smartphone).
abstract final class MemberTheme {
  static ThemeData light() =>
      ThemeData(useMaterial3: true, colorSchemeSeed: kBrandColor);

  static ThemeData dark() => ThemeData(
    useMaterial3: true,
    colorSchemeSeed: kBrandColor,
    brightness: Brightness.dark,
  );
}

/// Colori che le pagine usavano fissi: nel tema chiaro restano identici,
/// nel tema scuro vengono sostituiti da colori leggibili del tema.
extension AdaptiveColors on BuildContext {
  ColorScheme get _colors => Theme.of(this).colorScheme;

  bool get isDarkTheme => Theme.of(this).brightness == Brightness.dark;

  /// Sfondo pagina: [lightColor] nel tema chiaro, superficie nel tema scuro.
  Color pageBackground(Color lightColor) =>
      isDarkTheme ? _colors.surface : lightColor;

  /// Sfondo di card, pannelli e campi che nel tema chiaro sono bianchi.
  Color get cardBackground =>
      isDarkTheme ? _colors.surfaceContainer : Colors.white;

  /// Bordo grigio chiaro (0xFFE5E7EB) delle card e delle liste.
  Color get softBorder =>
      isDarkTheme ? _colors.outlineVariant : const Color(0xFFE5E7EB);

  /// Fondo leggermente colorato (es. Colors.green.shade50): nel tema scuro
  /// diventa una tinta del colore sulla superficie, con testo leggibile.
  Color tint(MaterialColor color) => isDarkTheme
      ? Color.alphaBlend(color.withValues(alpha: 0.22), _colors.surface)
      : color.shade50;

  /// Colore del marchio usato come testo/icona su fondo chiaro.
  Color get brandOnSurface => isDarkTheme ? _colors.primary : kBrandColor;

  /// Cerchio azzurro chiaro dietro le icone (0xFFE2F2FC).
  Color get brandSoftBackground =>
      isDarkTheme ? _colors.primaryContainer : const Color(0xFFE2F2FC);
}
