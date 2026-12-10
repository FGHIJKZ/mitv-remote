import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class _EllipticalGlowTransform extends GradientTransform {
  const _EllipticalGlowTransform({this.scaleX = 1.55});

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
    required this.idleStops,
    required this.activeStops,
    required this.splash,
  });

  final List<Color> idleStops;
  final List<Color> activeStops;
  final Color splash;
}

class AppGlassCardV15 extends StatefulWidget {
  const AppGlassCardV15({
    super.key,
    this.cardKey,
    required this.app,
    required this.isActive,
    this.isDropTarget = false,
    required this.onTap,
  });

  final Key? cardKey;
  final AppShortcutV2 app;
  final bool isActive;
  final bool isDropTarget;
  final VoidCallback onTap;

  @override
  State<AppGlassCardV15> createState() => _AppGlassCardV15State();
}

class _AppGlassCardV15State extends State<AppGlassCardV15> {
  bool _pressed = false;

  static _CardMattePalette _paletteFor(AppShortcutV2 app) => switch (app.id) {
        // Warm bronze-terracotta frosted matte (smooth natural falloff)
        'seemoviethai' => const _CardMattePalette(
            idleStops: [
              Color(0xFF603E35),
              Color(0xFF513430),
              Color(0xFF3E282A),
              Color(0xFF2F1F25),
            ],
            activeStops: [
              Color(0xFFA8704B),
              Color(0xFF8F5C3F),
              Color(0xFF704636),
              Color(0xFF56362F),
            ],
            splash: Color(0xFFD97706),
          ),
        // Deep wine-burgundy frosted matte (smooth natural falloff)
        'smarttube' => const _CardMattePalette(
            idleStops: [
              Color(0xFF592A3B),
              Color(0xFF4A2435),
              Color(0xFF391D2E),
              Color(0xFF2B1827),
            ],
            activeStops: [
              Color(0xFF983854),
              Color(0xFF7F2E48),
              Color(0xFF62243B),
              Color(0xFF491C30),
            ],
            splash: Color(0xFFE11D48),
          ),
        // Frosted slate-blue matte (smooth natural falloff)
        'playstore' || 'play_store' => const _CardMattePalette(
            idleStops: [
              Color(0xFF3D4E73),
              Color(0xFF344364),
              Color(0xFF2B3753),
              Color(0xFF232C44),
            ],
            activeStops: [
              Color(0xFF5372AA),
              Color(0xFF456093),
              Color(0xFF364D78),
              Color(0xFF2A3B5E),
            ],
            splash: Color(0xFF38BDF8),
          ),
        // Frosted plum-violet matte (smooth natural falloff)
        'yamby' => const _CardMattePalette(
            idleStops: [
              Color(0xFF594182),
              Color(0xFF4D3873),
              Color(0xFF3F2E61),
              Color(0xFF32244F),
            ],
            activeStops: [
              Color(0xFF805AB8),
              Color(0xFF6E4CA2),
              Color(0xFF5A3D87),
              Color(0xFF472F6C),
            ],
            splash: Color(0xFFA855F7),
          ),
        _ => _CardMattePalette(
            idleStops: [
              Color.lerp(const Color(0xFF383252), Color(app.brandColorHex), 0.30)!,
              Color.lerp(const Color(0xFF302B47), Color(app.brandColorHex), 0.24)!,
              Color.lerp(const Color(0xFF27223B), Color(app.brandColorHex), 0.17)!,
              Color.lerp(const Color(0xFF1F1B30), Color(app.brandColorHex), 0.11)!,
            ],
            activeStops: [
              Color.lerp(const Color(0xFF4A416B), Color(app.brandColorHex), 0.52)!,
              Color.lerp(const Color(0xFF3F375D), Color(app.brandColorHex), 0.42)!,
              Color.lerp(const Color(0xFF322C4D), Color(app.brandColorHex), 0.32)!,
              Color.lerp(const Color(0xFF27213B), Color(app.brandColorHex), 0.24)!,
            ],
            splash: Color(app.brandColorHex),
          ),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final palette = _paletteFor(widget.app);
    const radius = 22.0;
    final isActive = widget.isActive;
    final isDropTarget = widget.isDropTarget;
    final borderThickness = (isActive || isDropTarget) ? 2.0 : 1.0;

    // Wide, gentle 4-stop elliptical glow so color transitions organically across the card.
    final cardFill = RadialGradient(
      center: const Alignment(0, -0.06),
      radius: 0.88,
      transform: const _EllipticalGlowTransform(scaleX: 1.55),
      colors: isActive ? palette.activeStops : palette.idleStops,
      stops: const [0.0, 0.36, 0.72, 1.0],
    );

    // Whisper-soft diagonal frosted glass veil without harsh top banding.
    final frostedSheen = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Colors.white.withValues(alpha: isActive ? 0.09 : 0.065),
        Colors.white.withValues(alpha: isActive ? 0.03 : 0.02),
        Colors.transparent,
      ],
      stops: const [0.0, 0.48, 1.0],
    );

    final innerRadius = BorderRadius.circular(radius - borderThickness);

    final cardBody = ClipRRect(
      borderRadius: innerRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: (isActive ? palette.activeStops : palette.idleStops).last,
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
              splashColor: palette.splash.withValues(alpha: 0.24),
              highlightColor: Colors.white.withValues(alpha: 0.06),
              onHighlightChanged: (v) {
                if (_pressed != v) setState(() => _pressed = v);
              },
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onTap();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Center(
                  child: _MainBrandLockupV15(app: widget.app),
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
        scale: _pressed ? 0.96 : (isDropTarget ? 1.03 : 1.0),
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Container(
          padding: EdgeInsets.all(borderThickness),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: isDropTarget
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF4BE8FF),
                      Color(0xFF63F5D0),
                    ],
                  )
                : isActive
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
                          Colors.white.withValues(alpha: 0.19),
                          Colors.white.withValues(alpha: 0.10),
                          Colors.white.withValues(alpha: 0.05),
                        ],
                      ),
            boxShadow: (isActive || isDropTarget)
                ? [
                    BoxShadow(
                      color: tokens.cyanGlow.withValues(alpha: isDropTarget ? 0.45 : 0.32),
                      blurRadius: 16,
                      spreadRadius: 0.5,
                    ),
                    BoxShadow(
                      color: tokens.purpleGlow.withValues(alpha: 0.22),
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

class _MainBrandLockupV15 extends StatelessWidget {
  const _MainBrandLockupV15({required this.app});

  // Anchored to Yamby's 30x28 icon box and SmartTube's 16.5 label size.
  static const double _uniformIconW = 30.0;
  static const double _uniformIconH = 28.0;
  static const double _uniformFontSize = 16.5;

  final AppShortcutV2 app;

  Widget _logoAsset(String asset) {
    return SizedBox(
      width: _uniformIconW,
      height: _uniformIconH,
      child: Center(
        child: Image.asset(
          asset,
          width: _uniformIconW,
          height: _uniformIconH,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, _, _) => const Icon(Icons.tv_rounded, color: Colors.white, size: 22),
        ),
      ),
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
              _logoAsset('assets/icons/logo_seemoviethai_icon.png'),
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
              _logoAsset('assets/icons/logo_smarttube.png'),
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
              _logoAsset('assets/icons/logo_playstore.png'),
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
              _logoAsset('assets/icons/logo_yamby.png'),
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
                width: _uniformIconH,
                height: _uniformIconH,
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

class AppShortcutsGridV15 extends StatelessWidget {
  const AppShortcutsGridV15({
    super.key,
    required this.shortcuts,
    required this.activePackage,
    required this.onLaunch,
    required this.onSwap,
  });

  final List<AppShortcutV2> shortcuts;
  final String? activePackage;
  final ValueChanged<AppShortcutV2> onLaunch;
  final void Function(int fromIndex, int toIndex) onSwap;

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
                'กดค้างลากสลับตำแหน่ง',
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
            return LayoutBuilder(
              builder: (context, tileConstraints) {
                return DragTarget<int>(
                  onWillAcceptWithDetails: (details) => details.data != index,
                  onAcceptWithDetails: (details) {
                    HapticFeedback.lightImpact();
                    onSwap(details.data, index);
                  },
                  builder: (context, candidateData, _) {
                    final isHovered = candidateData.isNotEmpty;
                    final card = AppGlassCardV15(
                      cardKey: Key('btn_shortcut_v15_$index'),
                      app: app,
                      isActive: isActive,
                      isDropTarget: isHovered,
                      onTap: () => onLaunch(app),
                    );
                    return LongPressDraggable<int>(
                      data: index,
                      hapticFeedbackOnStart: true,
                      onDragStarted: () => HapticFeedback.mediumImpact(),
                      feedback: Material(
                        color: Colors.transparent,
                        child: Transform.scale(
                          scale: 1.04,
                          child: SizedBox(
                            width: tileConstraints.maxWidth,
                            height: tileConstraints.maxHeight,
                            child: AppGlassCardV15(
                              app: app,
                              isActive: true,
                              onTap: () {},
                            ),
                          ),
                        ),
                      ),
                      childWhenDragging: Opacity(
                        opacity: 0.28,
                        child: card,
                      ),
                      child: card,
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }
}
