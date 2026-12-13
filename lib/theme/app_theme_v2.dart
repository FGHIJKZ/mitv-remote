import 'package:material_ui/material_ui.dart';

enum AppThemePresetV23 {
  midnight('Midnight', Color(0xFF38BDF8), Color(0xFF171430)),
  amoled('AMOLED', Color(0xFF0A84FF), Color(0xFF000000)),
  graphite('Graphite', Color(0xFF64D2FF), Color(0xFF24242C)),
  cinema('Cinema', Color(0xFFFFB340), Color(0xFF1B1410));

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
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.sheetTop,
    required this.sheetBottom,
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
  final Color bgMid;
  final Color bgBottom;
  final Color sheetTop;
  final Color sheetBottom;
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

  static const midnightTokens = RemoteThemeColorsV2(
    bgTop: Color(0xFF0D0E1B),
    bgMid: Color(0xFF131126),
    bgBottom: Color(0xFF080912),
    sheetTop: Color(0xFF222134),
    sheetBottom: Color(0xFF12111D),
    glassFill: Color(0x16FFFFFF),
    glassBorder: Color(0x28FFFFFF),
    controlFill: Color(0xFF1B1931),
    cyanGlow: Color(0xFF38BDF8),
    purpleGlow: Color(0xFFA855F7),
    powerRed: Color(0xFFFF453A),
    onlineGreen: Color(0xFF30D158),
    warningAmber: Color(0xFFFF9F0A),
    mutedText: Color(0xFFA1A8C0),
  );

  static const amoledTokens = RemoteThemeColorsV2(
    bgTop: Color(0xFF000000),
    bgMid: Color(0xFF040406),
    bgBottom: Color(0xFF000000),
    sheetTop: Color(0xFF141418),
    sheetBottom: Color(0xFF070709),
    glassFill: Color(0x14FFFFFF),
    glassBorder: Color(0x26FFFFFF),
    controlFill: Color(0xFF121216),
    cyanGlow: Color(0xFF0A84FF),
    purpleGlow: Color(0xFF64D2FF),
    powerRed: Color(0xFFFF453A),
    onlineGreen: Color(0xFF30D158),
    warningAmber: Color(0xFFFF9F0A),
    mutedText: Color(0xFF98989F),
  );

  static const graphiteTokens = RemoteThemeColorsV2(
    bgTop: Color(0xFF1C1C22),
    bgMid: Color(0xFF16161B),
    bgBottom: Color(0xFF0F0F13),
    sheetTop: Color(0xFF282830),
    sheetBottom: Color(0xFF16161B),
    glassFill: Color(0x18FFFFFF),
    glassBorder: Color(0x2CFFFFFF),
    controlFill: Color(0xFF23232A),
    cyanGlow: Color(0xFF0A84FF),
    purpleGlow: Color(0xFF5E5CE6),
    powerRed: Color(0xFFFF453A),
    onlineGreen: Color(0xFF30D158),
    warningAmber: Color(0xFFFF9F0A),
    mutedText: Color(0xFFAEAEB2),
  );

  static const cinemaTokens = RemoteThemeColorsV2(
    bgTop: Color(0xFF16110D),
    bgMid: Color(0xFF1C140F),
    bgBottom: Color(0xFF0C0907),
    sheetTop: Color(0xFF261D17),
    sheetBottom: Color(0xFF140F0C),
    glassFill: Color(0x16FFF4E6),
    glassBorder: Color(0x28FFE4C4),
    controlFill: Color(0xFF231A14),
    cyanGlow: Color(0xFFFFB340),
    purpleGlow: Color(0xFFFF7A45),
    powerRed: Color(0xFFFF453A),
    onlineGreen: Color(0xFF30D158),
    warningAmber: Color(0xFFFFB340),
    mutedText: Color(0xFFB8A99A),
  );

  static const darkTokens = midnightTokens;

  @override
  RemoteThemeColorsV2 copyWith({
    Color? bgTop,
    Color? bgMid,
    Color? bgBottom,
    Color? sheetTop,
    Color? sheetBottom,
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
      bgMid: bgMid ?? this.bgMid,
      bgBottom: bgBottom ?? this.bgBottom,
      sheetTop: sheetTop ?? this.sheetTop,
      sheetBottom: sheetBottom ?? this.sheetBottom,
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
      bgMid: Color.lerp(bgMid, other.bgMid, t)!,
      bgBottom: Color.lerp(bgBottom, other.bgBottom, t)!,
      sheetTop: Color.lerp(sheetTop, other.sheetTop, t)!,
      sheetBottom: Color.lerp(sheetBottom, other.sheetBottom, t)!,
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
  static ThemeData forPreset(AppThemePresetV23 preset) {
    final tokens = switch (preset) {
      AppThemePresetV23.midnight => RemoteThemeColorsV2.midnightTokens,
      AppThemePresetV23.amoled => RemoteThemeColorsV2.amoledTokens,
      AppThemePresetV23.graphite => RemoteThemeColorsV2.graphiteTokens,
      AppThemePresetV23.cinema => RemoteThemeColorsV2.cinemaTokens,
    };
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: tokens.bgBottom,
      colorScheme: ColorScheme.dark(
        primary: tokens.cyanGlow,
        onPrimary: const Color(0xFF080A14),
        secondary: tokens.purpleGlow,
        surface: tokens.controlFill,
        onSurface: const Color(0xFFF8FAFC),
        error: tokens.powerRed,
      ),
      extensions: [tokens],
    );
  }

  static ThemeData get dark => forPreset(AppThemePresetV23.midnight);
}
