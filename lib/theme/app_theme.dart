import 'package:material_ui/material_ui.dart';

@immutable
class RemoteThemeColors extends ThemeExtension<RemoteThemeColors> {
  const RemoteThemeColors({
    required this.surfaceElevated,
    required this.controlSurface,
    required this.controlBorder,
    required this.accent,
    required this.powerRed,
    required this.connectedGreen,
    required this.warningAmber,
    required this.mutedText,
  });

  final Color surfaceElevated;
  final Color controlSurface;
  final Color controlBorder;
  final Color accent;
  final Color powerRed;
  final Color connectedGreen;
  final Color warningAmber;
  final Color mutedText;

  static const darkTokens = RemoteThemeColors(
    surfaceElevated: Color(0xFF141923),
    controlSurface: Color(0xFF1D2535),
    controlBorder: Color(0xFF2D3950),
    accent: Color(0xFF38BDF8),
    powerRed: Color(0xFFEF4444),
    connectedGreen: Color(0xFF22C55E),
    warningAmber: Color(0xFFF59E0B),
    mutedText: Color(0xFFCBD5E1),
  );

  static const lightTokens = RemoteThemeColors(
    surfaceElevated: Color(0xFFFFFFFF),
    controlSurface: Color(0xFFE2E8F0),
    controlBorder: Color(0xFFCBD5E1),
    accent: Color(0xFF0284C7),
    powerRed: Color(0xFFDC2626),
    connectedGreen: Color(0xFF16A34A),
    warningAmber: Color(0xFFD97706),
    mutedText: Color(0xFF475569),
  );

  @override
  RemoteThemeColors copyWith({
    Color? surfaceElevated,
    Color? controlSurface,
    Color? controlBorder,
    Color? accent,
    Color? powerRed,
    Color? connectedGreen,
    Color? warningAmber,
    Color? mutedText,
  }) {
    return RemoteThemeColors(
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      controlSurface: controlSurface ?? this.controlSurface,
      controlBorder: controlBorder ?? this.controlBorder,
      accent: accent ?? this.accent,
      powerRed: powerRed ?? this.powerRed,
      connectedGreen: connectedGreen ?? this.connectedGreen,
      warningAmber: warningAmber ?? this.warningAmber,
      mutedText: mutedText ?? this.mutedText,
    );
  }

  @override
  RemoteThemeColors lerp(ThemeExtension<RemoteThemeColors>? other, double t) {
    if (other is! RemoteThemeColors) return this;
    return RemoteThemeColors(
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      controlSurface: Color.lerp(controlSurface, other.controlSurface, t)!,
      controlBorder: Color.lerp(controlBorder, other.controlBorder, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      powerRed: Color.lerp(powerRed, other.powerRed, t)!,
      connectedGreen: Color.lerp(connectedGreen, other.connectedGreen, t)!,
      warningAmber: Color.lerp(warningAmber, other.warningAmber, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
    );
  }
}

abstract final class AppTheme {
  static ThemeData get dark {
    const tokens = RemoteThemeColors.darkTokens;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0B0E14),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF38BDF8),
        onPrimary: Color(0xFF082F49),
        secondary: Color(0xFF818CF8),
        surface: Color(0xFF141923),
        onSurface: Color(0xFFF8FAFC),
        error: Color(0xFFEF4444),
      ),
      extensions: const [tokens],
    );
  }

  static ThemeData get light {
    const tokens = RemoteThemeColors.lightTokens;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF0284C7),
        onPrimary: Colors.white,
        secondary: Color(0xFF4F46E5),
        surface: Colors.white,
        onSurface: Color(0xFF0F172A),
        error: Color(0xFFDC2626),
      ),
      extensions: const [tokens],
    );
  }
}
