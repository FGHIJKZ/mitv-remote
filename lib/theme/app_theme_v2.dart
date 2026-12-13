import 'package:material_ui/material_ui.dart';

enum AppThemePresetV23 {
  midnight('Midnight', Color(0xFF38BDF8), Color(0xFF171430)),
  graphite('iOS Dark', Color(0xFF0A84FF), Color(0xFF2B2C36)),
  amoled('AMOLED', Color(0xFF00F5A0), Color(0xFF000000)),
  cinema('Cinema', Color(0xFFF5C451), Color(0xFF14110D));

  const AppThemePresetV23(this.label, this.accentSwatch, this.bgSwatch);

  final String label;
  final Color accentSwatch;
  final Color bgSwatch;

  static AppThemePresetV23 fromName(String? name) {
    for (final p in values) {
      if (p.name == name) return p;
    }
    return AppThemePresetV23.midnight;
  }
}

@immutable
class RemoteThemeColorsV2 extends ThemeExtension<RemoteThemeColorsV2> {
  const RemoteThemeColorsV2({
    required this.isLight,
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.sheetTop,
    required this.sheetBottom,
    required this.glassFill,
    required this.glassBorder,
    required this.controlFill,
    required this.cardBase,
    required this.primaryText,
    required this.cyanGlow,
    required this.purpleGlow,
    required this.powerRed,
    required this.onlineGreen,
    required this.warningAmber,
    required this.mutedText,
  });

  final bool isLight;
  final Color bgTop;
  final Color bgMid;
  final Color bgBottom;
  final Color sheetTop;
  final Color sheetBottom;
  final Color glassFill;
  final Color glassBorder;
  final Color controlFill;
  final Color cardBase;
  final Color primaryText;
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

  static const midnightTokens = RemoteThemeColorsV2(
    isLight: false,
    bgTop: Color(0xFF0F1126),
    bgMid: Color(0xFF181434),
    bgBottom: Color(0xFF0A0B18),
    sheetTop: Color(0xFF25233E),
    sheetBottom: Color(0xFF131222),
    glassFill: Color(0x18FFFFFF),
    glassBorder: Color(0x2EFFFFFF),
    controlFill: Color(0xFF1F1D3A),
    cardBase: Color(0xFF1D1A33),
    primaryText: Color(0xFFF8FAFC),
    cyanGlow: Color(0xFF38BDF8),
    purpleGlow: Color(0xFFA855F7),
    powerRed: Color(0xFFFF453A),
    onlineGreen: Color(0xFF30D158),
    warningAmber: Color(0xFFFF9F0A),
    mutedText: Color(0xFFA6AEC8),
  );

  // Apple iOS Space Gray Liquid Glass Dark Mode (restored from v25)
  static const graphiteTokens = RemoteThemeColorsV2(
    isLight: false,
    bgTop: Color(0xFF2B2C36),
    bgMid: Color(0xFF20212A),
    bgBottom: Color(0xFF15161D),
    sheetTop: Color(0xFF343542),
    sheetBottom: Color(0xFF1E1F27),
    glassFill: Color(0x22FFFFFF),
    glassBorder: Color(0x3CFFFFFF),
    controlFill: Color(0xFF2E303C),
    cardBase: Color(0xFF252630),
    primaryText: Color(0xFFF8FAFC),
    cyanGlow: Color(0xFF0A84FF),
    purpleGlow: Color(0xFF5E5CE6),
    powerRed: Color(0xFFFF453A),
    onlineGreen: Color(0xFF30D158),
    warningAmber: Color(0xFFFF9F0A),
    mutedText: Color(0xFFC7C7CC),
  );

  // Pure #000000 Cyber Minimal OLED + Emerald-Mint Neon (#00F5A0)
  static const amoledTokens = RemoteThemeColorsV2(
    isLight: false,
    bgTop: Color(0xFF000000),
    bgMid: Color(0xFF000000),
    bgBottom: Color(0xFF000000),
    sheetTop: Color(0xFF0A0D0C),
    sheetBottom: Color(0xFF000000),
    glassFill: Color(0xFF050505),
    glassBorder: Color(0x5500F5A0),
    controlFill: Color(0xFF0C1210),
    cardBase: Color(0xFF060908),
    primaryText: Color(0xFFF1FDF8),
    cyanGlow: Color(0xFF00F5A0),
    purpleGlow: Color(0xFF00D9F5),
    powerRed: Color(0xFFFF453A),
    onlineGreen: Color(0xFF00F5A0),
    warningAmber: Color(0xFFFFB300),
    mutedText: Color(0xFF8CA69C),
  );

  // Crisp Obsidian Dark + Metallic Champagne Gold (#F5C451) — zero hazy wash
  static const cinemaTokens = RemoteThemeColorsV2(
    isLight: false,
    bgTop: Color(0xFF12100C),
    bgMid: Color(0xFF0E0C09),
    bgBottom: Color(0xFF090806),
    sheetTop: Color(0xFF1D1913),
    sheetBottom: Color(0xFF100E0A),
    glassFill: Color(0xFF1B1712),
    glassBorder: Color(0x88F5C451),
    controlFill: Color(0xFF221D16),
    cardBase: Color(0xFF191510),
    primaryText: Color(0xFFFFFFFF),
    cyanGlow: Color(0xFFF5C451),
    purpleGlow: Color(0xFFE07A38),
    powerRed: Color(0xFFFF453A),
    onlineGreen: Color(0xFF30D158),
    warningAmber: Color(0xFFF5C451),
    mutedText: Color(0xFFCBBBA4),
  );

  static const darkTokens = midnightTokens;

  @override
  RemoteThemeColorsV2 copyWith({
    bool? isLight,
    Color? bgTop,
    Color? bgMid,
    Color? bgBottom,
    Color? sheetTop,
    Color? sheetBottom,
    Color? glassFill,
    Color? glassBorder,
    Color? controlFill,
    Color? cardBase,
    Color? primaryText,
    Color? cyanGlow,
    Color? purpleGlow,
    Color? powerRed,
    Color? onlineGreen,
    Color? warningAmber,
    Color? mutedText,
  }) {
    return RemoteThemeColorsV2(
      isLight: isLight ?? this.isLight,
      bgTop: bgTop ?? this.bgTop,
      bgMid: bgMid ?? this.bgMid,
      bgBottom: bgBottom ?? this.bgBottom,
      sheetTop: sheetTop ?? this.sheetTop,
      sheetBottom: sheetBottom ?? this.sheetBottom,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      controlFill: controlFill ?? this.controlFill,
      cardBase: cardBase ?? this.cardBase,
      primaryText: primaryText ?? this.primaryText,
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
      isLight: t < 0.5 ? isLight : other.isLight,
      bgTop: Color.lerp(bgTop, other.bgTop, t)!,
      bgMid: Color.lerp(bgMid, other.bgMid, t)!,
      bgBottom: Color.lerp(bgBottom, other.bgBottom, t)!,
      sheetTop: Color.lerp(sheetTop, other.sheetTop, t)!,
      sheetBottom: Color.lerp(sheetBottom, other.sheetBottom, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      controlFill: Color.lerp(controlFill, other.controlFill, t)!,
      cardBase: Color.lerp(cardBase, other.cardBase, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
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
  static ThemeData forPreset(AppThemePresetV23 preset) {
    final tokens = switch (preset) {
      AppThemePresetV23.midnight => RemoteThemeColorsV2.midnightTokens,
      AppThemePresetV23.graphite => RemoteThemeColorsV2.graphiteTokens,
      AppThemePresetV23.amoled => RemoteThemeColorsV2.amoledTokens,
      AppThemePresetV23.cinema => RemoteThemeColorsV2.cinemaTokens,
    };
    if (tokens.isLight) {
      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: tokens.bgBottom,
        colorScheme: ColorScheme.light(
          primary: tokens.cyanGlow,
          onPrimary: Colors.white,
          secondary: tokens.purpleGlow,
          surface: tokens.sheetTop,
          onSurface: tokens.primaryText,
          error: tokens.powerRed,
        ),
        extensions: [tokens],
      );
    }
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: tokens.bgBottom,
      colorScheme: ColorScheme.dark(
        primary: tokens.cyanGlow,
        onPrimary: const Color(0xFF080A14),
        secondary: tokens.purpleGlow,
        surface: tokens.controlFill,
        onSurface: tokens.primaryText,
        error: tokens.powerRed,
      ),
      extensions: [tokens],
    );
  }

  static ThemeData get dark => forPreset(AppThemePresetV23.midnight);
}
