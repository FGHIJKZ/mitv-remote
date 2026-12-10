import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class _EllipticalGlowTransform extends GradientTransform {
  const _EllipticalGlowTransform({this.scaleX = 1.42});

  final double scaleX;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final cx = bounds.center.dx;
    final cy = bounds.center.dy;
    return Matrix4.translationValues(cx, cy, 0)
      ..multiply(Matrix4.diagonal3Values(scaleX, 1.0, 1.0))
      ..multiply(Matrix4.translationValues(-cx, -cy, 0));
  }
}

class _CardMattePalette {
  const _CardMattePalette({
    required this.idleCenter,
    required this.idleMid,
    required this.idleEdge,
    required this.activeCenter,
    required this.activeMid,
    required this.activeEdge,
    required this.splash,
  });

  final Color idleCenter;
  final Color idleMid;
  final Color idleEdge;
  final Color activeCenter;
  final Color activeMid;
  final Color activeEdge;
  final Color splash;
}

class AppGlassCardV14 extends StatefulWidget {
  const AppGlassCardV14({
    super.key,
    this.cardKey,
    required this.app,
    required this.isActive,
    required this.onTap,
    this.onLongPress,
  });

  final Key? cardKey;
  final AppShortcutV2 app;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  State<AppGlassCardV14> createState() => _AppGlassCardV14State();
}

class _AppGlassCardV14State extends State<AppGlassCardV14> {
  bool _pressed = false;

  static _CardMattePalette _paletteFor(AppShortcutV2 app) => switch (app.id) {
        // Warm bronze-terracotta frosted matte (reference MONOMAX warmth)
        'seemoviethai' => const _CardMattePalette(
            idleCenter: Color(0xFF734836),
            idleMid: Color(0xFF4F322E),
            idleEdge: Color(0xFF332127),
            activeCenter: Color(0xFFBA7B50),
            activeMid: Color(0xFF8C563C),
            activeEdge: Color(0xFF5D3933),
            splash: Color(0xFFD97706),
          ),
        // Deep wine-burgundy frosted matte (reference YouTube / Netflix)
        'smarttube' => const _CardMattePalette(
            idleCenter: Color(0xFF6B2B3F),
            idleMid: Color(0xFF492034),
            idleEdge: Color(0xFF2E1A2A),
            activeCenter: Color(0xFFA83A58),
            activeMid: Color(0xFF782843),
            activeEdge: Color(0xFF4D1E34),
            splash: Color(0xFFE11D48),
          ),
        // Frosted slate-blue matte (reference Disney+)
        'playstore' || 'play_store' => const _CardMattePalette(
            idleCenter: Color(0xFF445882),
            idleMid: Color(0xFF334162),
            idleEdge: Color(0xFF252E47),
            activeCenter: Color(0xFF5B7CB8),
            activeMid: Color(0xFF415D90),
            activeEdge: Color(0xFF2C3F64),
            splash: Color(0xFF38BDF8),
          ),
        // Frosted plum-violet matte (reference oneD)
        'yamby' => const _CardMattePalette(
            idleCenter: Color(0xFF684A96),
            idleMid: Color(0xFF4E3775),
            idleEdge: Color(0xFF362655),
            activeCenter: Color(0xFF8D63C9),
            activeMid: Color(0xFF6C4AA1),
            activeEdge: Color(0xFF4B3273),
            splash: Color(0xFFA855F7),
          ),
        _ => _CardMattePalette(
            idleCenter: Color.lerp(const Color(0xFF3A3454), Color(app.brandColorHex), 0.34)!,
            idleMid: Color.lerp(const Color(0xFF2B2642), Color(app.brandColorHex), 0.22)!,
            idleEdge: Color.lerp(const Color(0xFF211C33), Color(app.brandColorHex), 0.12)!,
            activeCenter: Color.lerp(const Color(0xFF4C436D), Color(app.brandColorHex), 0.56)!,
            activeMid: Color.lerp(const Color(0xFF383154), Color(app.brandColorHex), 0.40)!,
            activeEdge: Color.lerp(const Color(0xFF28223D), Color(app.brandColorHex), 0.26)!,
            splash: Color(app.brandColorHex),
          ),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final palette = _paletteFor(widget.app);
    const radius = 22.0;
    final isActive = widget.isActive;
    final borderThickness = isActive ? 2.0 : 1.0;

    // Tight elliptical matte bloom centered behind the logo so falloff stays inside the card.
    final cardFill = RadialGradient(
      center: const Alignment(0, -0.05),
      radius: 0.65,
      transform: const _EllipticalGlowTransform(scaleX: 1.42),
      colors: [
        isActive ? palette.activeCenter : palette.idleCenter,
        isActive ? palette.activeMid : palette.idleMid,
        isActive ? palette.activeEdge : palette.idleEdge,
      ],
      stops: const [0.0, 0.54, 1.0],
    );

    // Subtle frosted milky surface lift from top to bottom.
    final frostedSheen = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.white.withValues(alpha: isActive ? 0.14 : 0.10),
        Colors.white.withValues(alpha: isActive ? 0.04 : 0.03),
        Colors.transparent,
      ],
      stops: const [0.0, 0.45, 1.0],
    );

    final innerRadius = BorderRadius.circular(radius - borderThickness);

    final cardBody = ClipRRect(
      borderRadius: innerRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isActive ? palette.activeEdge : palette.idleEdge,
          gradient: cardFill,
          borderRadius: innerRadius,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: frostedSheen,
            borderRadius: innerRadius,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: widget.cardKey,
              borderRadius: innerRadius,
              splashColor: palette.splash.withValues(alpha: 0.26),
              highlightColor: Colors.white.withValues(alpha: 0.07),
              onHighlightChanged: (v) {
                if (_pressed != v) setState(() => _pressed = v);
              },
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onTap();
              },
              onLongPress: widget.onLongPress == null
                  ? null
                  : () {
                      HapticFeedback.mediumImpact();
                      widget.onLongPress!();
                    },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Center(
                  child: _MainBrandLockupV14(app: widget.app),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: 'เปิด ${widget.app.label}',
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Container(
          padding: EdgeInsets.all(borderThickness),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: isActive
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF4BE8FF),
                      Color(0xFF8B7BFF),
                      Color(0xFFB36CFF),
                    ],
                  )
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0.11),
                      Colors.white.withValues(alpha: 0.06),
                    ],
                  ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: tokens.cyanGlow.withValues(alpha: 0.34),
                      blurRadius: 16,
                      spreadRadius: 0.5,
                    ),
                    BoxShadow(
                      color: tokens.purpleGlow.withValues(alpha: 0.24),
                      blurRadius: 20,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: cardBody,
        ),
      ),
    );
  }
}

class _MainBrandLockupV14 extends StatelessWidget {
  const _MainBrandLockupV14({required this.app});

  // Anchored to SmartTube's 16.5 label size so all cards share uniform typography.
  static const double _uniformFontSize = 16.5;

  final AppShortcutV2 app;

  Widget _logoAsset(String asset, double width, double height) {
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => Icon(Icons.tv_rounded, color: Colors.white, size: height * 0.8),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: switch (app.id) {
        'seemoviethai' => Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _logoAsset('assets/icons/logo_seemoviethai_icon.png', 28, 28),
              const SizedBox(width: 7),
              Image.asset(
                'assets/icons/logo_seemoviethai_wordmark.png',
                height: 18.5,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) => const Text(
                  'SEEMOVIEthai',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: _uniformFontSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        'smarttube' => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _logoAsset('assets/icons/logo_smarttube.png', 36, 28),
              const SizedBox(width: 8),
              const Text(
                'SmartTube',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _uniformFontSize,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        'playstore' || 'play_store' => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _logoAsset('assets/icons/logo_playstore.png', 28, 28),
              const SizedBox(width: 8),
              const Text(
                'Play Store',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _uniformFontSize,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        'yamby' => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _logoAsset('assets/icons/logo_yamby.png', 30, 28),
              const SizedBox(width: 8),
              const Text(
                'YAMBY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _uniformFontSize,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        _ => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Color(app.brandColorHex).withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Color(app.brandColorHex).withValues(alpha: 0.55)),
                ),
                child: const Icon(Icons.live_tv_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                app.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: _uniformFontSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
      },
    );
  }
}

class AppShortcutsGridV14 extends StatelessWidget {
  const AppShortcutsGridV14({
    super.key,
    required this.shortcuts,
    required this.activePackage,
    required this.onLaunch,
    required this.onCustomize,
  });

  final List<AppShortcutV2> shortcuts;
  final String? activePackage;
  final ValueChanged<AppShortcutV2> onLaunch;
  final void Function(int index, AppShortcutV2 current) onCustomize;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'แอพ',
                style: textTheme.labelLarge?.copyWith(
                  color: tokens.mutedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'กดค้างเพื่อแก้ไข',
                style: textTheme.labelSmall?.copyWith(color: tokens.mutedText),
              ),
            ],
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: shortcuts.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.08,
          ),
          itemBuilder: (context, index) {
            final app = shortcuts[index];
            final isActive = activePackage != null && activePackage == app.packageName;
            return AppGlassCardV14(
              cardKey: Key('btn_shortcut_v14_$index'),
              app: app,
              isActive: isActive,
              onTap: () => onLaunch(app),
              onLongPress: () => onCustomize(index, app),
            );
          },
        ),
      ],
    );
  }
}
