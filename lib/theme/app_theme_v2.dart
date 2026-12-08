import 'package:material_ui/material_ui.dart';

@immutable
class RemoteThemeColorsV2 extends ThemeExtension<RemoteThemeColorsV2> {
  const RemoteThemeColorsV2({
    required this.bgTop,
    required this.bgBottom,
    required this.glassFill,
    required this.glassBorder,
    required this.controlFill,
    required this.cyanGlow,
    required this.purpleGlow,
    required this.powerRed,
    required this.onlineGreen,
    required this.warningAmber,
    required this.mutedText,
  });

  final Color bgTop;
  final Color bgBottom;
  final Color glassFill;
  final Color glassBorder;
  final Color controlFill;
  final Color cyanGlow;
  final Color purpleGlow;
  final Color powerRed;
  final Color onlineGreen;
  final Color warningAmber;
  final Color mutedText;

  LinearGradient get accentGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [cyanGlow, purpleGlow],
      );

  static const darkTokens = RemoteThemeColorsV2(
    bgTop: Color(0xFF0B0D18),
    bgBottom: Color(0xFF080911),
    glassFill: Color(0x12FFFFFF),
    glassBorder: Color(0x1FFFFFFF),
    controlFill: Color(0xFF171A2B),
    cyanGlow: Color(0xFF38BDF8),
    purpleGlow: Color(0xFFA855F7),
    powerRed: Color(0xFFEF4444),
    onlineGreen: Color(0xFF22C55E),
    warningAmber: Color(0xFFF59E0B),
    mutedText: Color(0xFF94A3B8),
  );

  static const lightTokens = RemoteThemeColorsV2(
    bgTop: Color(0xFFF1F5F9),
    bgBottom: Color(0xFFE2E8F0),
    glassFill: Color(0xFFFFFFFF),
    glassBorder: Color(0xFFCBD5E1),
    controlFill: Color(0xFFE2E8F0),
    cyanGlow: Color(0xFF0284C7),
    purpleGlow: Color(0xFF7C3AED),
    powerRed: Color(0xFFDC2626),
    onlineGreen: Color(0xFF16A34A),
    warningAmber: Color(0xFFD97706),
    mutedText: Color(0xFF475569),
  );

  @override
  RemoteThemeColorsV2 copyWith({
    Color? bgTop,
    Color? bgBottom,
    Color? glassFill,
    Color? glassBorder,
    Color? controlFill,
    Color? cyanGlow,
    Color? purpleGlow,
    Color? powerRed,
    Color? onlineGreen,
    Color? warningAmber,
    Color? mutedText,
  }) {
    return RemoteThemeColorsV2(
      bgTop: bgTop ?? this.bgTop,
      bgBottom: bgBottom ?? this.bgBottom,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      controlFill: controlFill ?? this.controlFill,
      cyanGlow: cyanGlow ?? this.cyanGlow,
      purpleGlow: purpleGlow ?? this.purpleGlow,
      powerRed: powerRed ?? this.powerRed,
      onlineGreen: onlineGreen ?? this.onlineGreen,
      warningAmber: warningAmber ?? this.warningAmber,
      mutedText: mutedText ?? this.mutedText,
    );
  }

  @override
  RemoteThemeColorsV2 lerp(ThemeExtension<RemoteThemeColorsV2>? other, double t) {
    if (other is! RemoteThemeColorsV2) return this;
    return RemoteThemeColorsV2(
      bgTop: Color.lerp(bgTop, other.bgTop, t)!,
      bgBottom: Color.lerp(bgBottom, other.bgBottom, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      controlFill: Color.lerp(controlFill, other.controlFill, t)!,
      cyanGlow: Color.lerp(cyanGlow, other.cyanGlow, t)!,
      purpleGlow: Color.lerp(purpleGlow, other.purpleGlow, t)!,
      powerRed: Color.lerp(powerRed, other.powerRed, t)!,
      onlineGreen: Color.lerp(onlineGreen, other.onlineGreen, t)!,
      warningAmber: Color.lerp(warningAmber, other.warningAmber, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
    );
  }
}

abstract final class AppThemeV2 {
  static ThemeData get dark {
    const tokens = RemoteThemeColorsV2.darkTokens;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: tokens.bgBottom,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF38BDF8),
        onPrimary: Color(0xFF082F49),
        secondary: Color(0xFFA855F7),
        surface: Color(0xFF131626),
        onSurface: Color(0xFFF8FAFC),
        error: Color(0xFFEF4444),
      ),
      extensions: const [tokens],
    );
  }

  static ThemeData get light {
    const tokens = RemoteThemeColorsV2.lightTokens;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: tokens.bgBottom,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF0284C7),
        onPrimary: Colors.white,
        secondary: Color(0xFF7C3AED),
        surface: Colors.white,
        onSurface: Color(0xFF0F172A),
        error: Color(0xFFDC2626),
      ),
      extensions: const [tokens],
    );
  }
}
