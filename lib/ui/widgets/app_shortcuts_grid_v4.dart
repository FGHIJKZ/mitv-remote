import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class AppGlassCardV4 extends StatefulWidget {
  const AppGlassCardV4({
    super.key,
    this.cardKey,
    required this.app,
    required this.isActive,
    required this.onTap,
    this.onLongPress,
    this.compact = false,
  });

  final Key? cardKey;
  final AppShortcutV2 app;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool compact;

  @override
  State<AppGlassCardV4> createState() => _AppGlassCardV4State();
}

class _AppGlassCardV4State extends State<AppGlassCardV4> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final brandColor = Color(widget.app.brandColorHex);
    final radius = widget.compact ? 18.0 : 20.0;
    final isActive = widget.isActive;

    return Semantics(
      button: true,
      label: 'เปิด ${widget.app.label}',
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Container(
          padding: EdgeInsets.all(isActive ? 2.0 : 1.0),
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
                      Colors.white.withValues(alpha: 0.14),
                      Colors.white.withValues(alpha: 0.04),
                    ],
                  ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: tokens.cyanGlow.withValues(alpha: 0.34),
                      blurRadius: 18,
                      spreadRadius: 0.5,
                    ),
                    BoxShadow(
                      color: tokens.purpleGlow.withValues(alpha: 0.24),
                      blurRadius: 22,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(radius - (isActive ? 2.0 : 1.0)),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              decoration: BoxDecoration(
                color: const Color(0xFF19162B),
                gradient: RadialGradient(
                  center: const Alignment(0, -0.15),
                  radius: 1.05,
                  colors: [
                    brandColor.withValues(alpha: isActive ? 0.38 : 0.25),
                    const Color(0xFF1D1930),
                    const Color(0xFF141122),
                  ],
                  stops: const [0.0, 0.62, 1.0],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Subtle top frosted glass sheen
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.08),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.45],
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    key: widget.cardKey,
                    splashColor: brandColor.withValues(alpha: 0.22),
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
                      padding: EdgeInsets.symmetric(
                        horizontal: widget.compact ? 10 : 14,
                        vertical: widget.compact ? 8 : 10,
                      ),
                      child: Center(
                        child: _BrandLogoLockupV4(
                          app: widget.app,
                          compact: widget.compact,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandLogoLockupV4 extends StatelessWidget {
  const _BrandLogoLockupV4({required this.app, required this.compact});

  final AppShortcutV2 app;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final brandColor = Color(app.brandColorHex);

    switch (app.id) {
      case 'netflix':
        return Text(
          'NETFLIX',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: const Color(0xFFE50914),
            fontSize: compact ? 20 : 24,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.0,
            shadows: [
              Shadow(
                color: const Color(0xFFE50914).withValues(alpha: 0.35),
                blurRadius: 12,
              ),
            ],
          ),
        );

      case 'youtube':
        return Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: compact ? 28 : 34,
              height: compact ? 20 : 24,
              decoration: BoxDecoration(
                color: const Color(0xFFFF0000),
                borderRadius: BorderRadius.circular(compact ? 6 : 7),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF0000).withValues(alpha: 0.45),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: compact ? 16 : 20,
              ),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                'YouTube',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 17 : 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
            ),
          ],
        );

      case 'disney_hotstar':
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CustomPaint(
              size: Size(compact ? 74 : 90, compact ? 14 : 16),
              painter: const _DisneyArcPainter(),
            ),
            Transform.translate(
              offset: const Offset(0, -3),
              child: RichText(
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Disney',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 18 : 22,
                        fontWeight: FontWeight.w800,
                        fontStyle: FontStyle.italic,
                        letterSpacing: 0.2,
                      ),
                    ),
                    TextSpan(
                      text: '+',
                      style: TextStyle(
                        color: const Color(0xFF56CCF2),
                        fontSize: compact ? 20 : 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

      case 'prime_video':
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RichText(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'prime ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 15 : 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  TextSpan(
                    text: 'video',
                    style: TextStyle(
                      color: const Color(0xFFD6F3FF),
                      fontSize: compact ? 15 : 18,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            CustomPaint(
              size: Size(compact ? 58 : 72, 10),
              painter: const _PrimeSmilePainter(),
            ),
          ],
        );
    }

    // Apps with local icon assets (Yamby, SmartTube, SEEMOVIEthai, Play Store)
    if (app.assetPath != null) {
      final iconSize = compact ? 30.0 : 38.0;
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(compact ? 9 : 11),
              boxShadow: [
                BoxShadow(
                  color: brandColor.withValues(alpha: 0.40),
                  blurRadius: 12,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(compact ? 9 : 11),
              child: Image.asset(
                app.assetPath!,
                width: iconSize,
                height: iconSize,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: brandColor.withValues(alpha: 0.25),
                  child: Icon(Icons.tv_rounded, color: brandColor, size: iconSize * 0.65),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: _styledAssetLabel(app, compact),
          ),
        ],
      );
    }

    // Custom user-added app shortcut
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: compact ? 28 : 34,
          height: compact ? 28 : 34,
          decoration: BoxDecoration(
            color: brandColor.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: brandColor.withValues(alpha: 0.55)),
          ),
          child: Icon(Icons.live_tv_rounded, color: Colors.white, size: compact ? 16 : 19),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Text(
            app.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _styledAssetLabel(AppShortcutV2 app, bool compact) {
    final fontSize = compact ? 14.5 : 16.5;
    if (app.id == 'smarttube') {
      return RichText(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          children: [
            TextSpan(
              text: 'Smart',
              style: TextStyle(
                color: Colors.white,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            TextSpan(
              text: 'Tube',
              style: TextStyle(
                color: const Color(0xFFFF4D6D),
                fontSize: fontSize,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      );
    }
    if (app.id == 'seemoviethai') {
      return RichText(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          children: [
            TextSpan(
              text: 'SEEMOVIE',
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 12.5 : 14.0,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.2,
              ),
            ),
            TextSpan(
              text: 'thai',
              style: TextStyle(
                color: const Color(0xFFFFB74D),
                fontSize: compact ? 12.5 : 14.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }
    return Text(
      app.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: Colors.white,
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
    );
  }
}

class _DisneyArcPainter extends CustomPainter {
  const _DisneyArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x33FFFFFF), Color(0xFFFFFFFF), Color(0xFF56CCF2)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.95)
      ..quadraticBezierTo(
        size.width * 0.48,
        -size.height * 0.35,
        size.width * 0.92,
        size.height * 0.85,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PrimeSmilePainter extends CustomPainter {
  const _PrimeSmilePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00A8E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.06, size.height * 0.2)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 1.05,
        size.width * 0.92,
        size.height * 0.25,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AppShortcutsGridV4 extends StatelessWidget {
  const AppShortcutsGridV4({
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
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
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
                'กดค้างเพื่อเปลี่ยน',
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
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.82,
          ),
          itemBuilder: (context, index) {
            final app = shortcuts[index];
            final isActive = activePackage != null && activePackage == app.packageName;
            return AppGlassCardV4(
              cardKey: Key('btn_shortcut_v4_$index'),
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
