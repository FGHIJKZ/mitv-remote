import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class _EllipticalGlowTransform extends GradientTransform {
  const _EllipticalGlowTransform({this.scaleX = 1.65});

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
    required this.idleEdge,
    required this.activeCenter,
    required this.activeEdge,
    required this.splash,
  });

  final Color idleCenter;
  final Color idleEdge;
  final Color activeCenter;
  final Color activeEdge;
  final Color splash;
}

class AppGlassCardV13 extends StatefulWidget {
  const AppGlassCardV13({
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
  State<AppGlassCardV13> createState() => _AppGlassCardV13State();
}

class _AppGlassCardV13State extends State<AppGlassCardV13> {
  bool _pressed = false;

  static _CardMattePalette _paletteFor(AppShortcutV2 app) => switch (app.id) {
        // Warm bronze-terracotta matte (active pops warmly like MONOMAX reference)
        'seemoviethai' => const _CardMattePalette(
            idleCenter: Color(0xFF4B302C),
            idleEdge: Color(0xFF2D1E25),
            activeCenter: Color(0xFF9E6846),
            activeEdge: Color(0xFF5D3A30),
            splash: Color(0xFFB45309),
          ),
        // Deep burgundy-crimson matte (like YouTube / Netflix reference)
        'smarttube' => const _CardMattePalette(
            idleCenter: Color(0xFF432333),
            idleEdge: Color(0xFF271A29),
            activeCenter: Color(0xFF8A3047),
            activeEdge: Color(0xFF4E2133),
            splash: Color(0xFFE11D48),
          ),
        // Calm navy-slate matte (like Disney+ reference)
        'playstore' || 'play_store' => const _CardMattePalette(
            idleCenter: Color(0xFF33405E),
            idleEdge: Color(0xFF22293F),
            activeCenter: Color(0xFF486694),
            activeEdge: Color(0xFF2B3E5E),
            splash: Color(0xFF38BDF8),
          ),
        // Muted plum-violet matte (like oneD reference)
        'yamby' => const _CardMattePalette(
            idleCenter: Color(0xFF483369),
            idleEdge: Color(0xFF2E2246),
            activeCenter: Color(0xFF724CA6),
            activeEdge: Color(0xFF442E68),
            splash: Color(0xFFA855F7),
          ),
        _ => _CardMattePalette(
            idleCenter: Color.lerp(const Color(0xFF2B2540), Color(app.brandColorHex), 0.24)!,
            idleEdge: Color.lerp(const Color(0xFF1F1B30), Color(app.brandColorHex), 0.12)!,
            activeCenter: Color.lerp(const Color(0xFF3A3154), Color(app.brandColorHex), 0.48)!,
            activeEdge: Color.lerp(const Color(0xFF27213B), Color(app.brandColorHex), 0.28)!,
            splash: Color(app.brandColorHex),
          ),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final palette = _paletteFor(widget.app);
    const radius = 22.0;
    final isActive = widget.isActive;

    // Elliptical matte frosted glow: fills 100% of card width in its own hue, no dark cutouts.
    final cardFill = RadialGradient(
      center: const Alignment(0, -0.04),
      radius: 0.95,
      transform: const _EllipticalGlowTransform(scaleX: 1.65),
      colors: [
        isActive ? palette.activeCenter : palette.idleCenter,
        isActive ? palette.activeEdge : palette.idleEdge,
      ],
      stops: const [0.0, 1.0],
    );

    final innerRadius = BorderRadius.circular(isActive ? radius - 2.0 : radius);

    final cardBody = ClipRRect(
      borderRadius: innerRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isActive ? palette.activeEdge : palette.idleEdge,
          gradient: cardFill,
          borderRadius: innerRadius,
          border: isActive
              ? null
              : Border.all(
                  color: Colors.white.withValues(alpha: 0.11),
                  width: 1.0,
                ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: widget.cardKey,
            borderRadius: innerRadius,
            splashColor: palette.splash.withValues(alpha: 0.26),
            highlightColor: Colors.white.withValues(alpha: 0.06),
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Center(
                child: _MainBrandLockupV13(app: widget.app),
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
          padding: EdgeInsets.all(isActive ? 2.0 : 0.0),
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
                : null,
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
                      color: Colors.black.withValues(alpha: 0.20),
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

class _MainBrandLockupV13 extends StatelessWidget {
  const _MainBrandLockupV13({required this.app});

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
              _logoAsset('assets/icons/logo_seemoviethai_icon.png', 30, 30),
              const SizedBox(width: 7),
              Image.asset(
                'assets/icons/logo_seemoviethai_wordmark.png',
                height: 24,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) => const Text(
                  'SEEMOVIEthai',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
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
                  fontSize: 16.5,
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
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        'yamby' => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _logoAsset('assets/icons/logo_yamby.png', 32, 30),
              const SizedBox(width: 8),
              const Text(
                'YAMBY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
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
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
      },
    );
  }
}

class AppShortcutsGridV13 extends StatelessWidget {
  const AppShortcutsGridV13({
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
            return AppGlassCardV13(
              cardKey: Key('btn_shortcut_v13_$index'),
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
