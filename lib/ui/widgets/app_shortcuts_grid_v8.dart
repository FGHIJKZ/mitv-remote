import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class AppGlassCardV8 extends StatefulWidget {
  const AppGlassCardV8({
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
  State<AppGlassCardV8> createState() => _AppGlassCardV8State();
}

class _AppGlassCardV8State extends State<AppGlassCardV8> {
  bool _pressed = false;

  static Color _matteTintFor(AppShortcutV2 app) => switch (app.id) {
        'seemoviethai' => const Color(0xFF9C4221),
        'smarttube' => const Color(0xFF881337),
        'playstore' || 'play_store' => const Color(0xFF1E3A5F),
        'yamby' => const Color(0xFF581C87),
        'youtube' => const Color(0xFF7F1D1D),
        'netflix' => const Color(0xFF7F1D2D),
        'disney_hotstar' => const Color(0xFF1E3A8A),
        'ais_play' => const Color(0xFF374151),
        'monomax' => const Color(0xFF9A5B30),
        'oned' => const Color(0xFF4C1D95),
        'prime_video' => const Color(0xFF0C4A6E),
        _ => Color(app.brandColorHex),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final tint = _matteTintFor(widget.app);
    final radius = widget.compact ? 16.0 : 20.0;
    final isActive = widget.isActive;
    final isSeeMovie = widget.app.id == 'seemoviethai';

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
                : null,
            border: isActive
                ? null
                : Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 1.0,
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
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(radius - (isActive ? 2.0 : 1.0)),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.1),
                  radius: 1.15,
                  colors: [
                    Color.lerp(const Color(0xFF1D1A2D), tint, isActive ? 0.42 : 0.30)!,
                    Color.lerp(const Color(0xFF1A1728), tint, 0.16)!,
                    const Color(0xFF151322),
                  ],
                  stops: const [0.0, 0.62, 1.0],
                ),
              ),
              child: InkWell(
                key: widget.cardKey,
                splashColor: tint.withValues(alpha: 0.28),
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
                child: isSeeMovie
                    ? Image.asset(
                        'assets/icons/seemoviethai.webp',
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.high,
                        errorBuilder: (_, _, _) => Center(
                          child: _OfficialBrandLockupV8(
                            app: widget.app,
                            compact: widget.compact,
                          ),
                        ),
                      )
                    : Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.compact ? 8 : 12,
                          vertical: widget.compact ? 6 : 8,
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _OfficialBrandLockupV8(
                              app: widget.app,
                              compact: widget.compact,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OfficialBrandLockupV8 extends StatelessWidget {
  const _OfficialBrandLockupV8({required this.app, required this.compact});

  final AppShortcutV2 app;
  final bool compact;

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
    final s = compact ? 0.86 : 1.0;

    switch (app.id) {
      case 'smarttube':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _logoAsset('assets/icons/logo_smarttube.png', 40 * s, 32 * s),
            SizedBox(width: 9 * s),
            Text(
              'SmartTube',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17 * s,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ],
        );

      case 'playstore':
      case 'play_store':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _logoAsset('assets/icons/logo_playstore.png', 30 * s, 30 * s),
            SizedBox(width: 9 * s),
            Text(
              'Play Store',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17 * s,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ],
        );

      case 'yamby':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _logoAsset('assets/icons/logo_yamby.png', 34 * s, 32 * s),
            SizedBox(width: 9 * s),
            Text(
              'YAMBY',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18 * s,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ],
        );

      case 'youtube':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _logoAsset('assets/icons/logo_youtube.png', 34 * s, 26 * s),
            SizedBox(width: 7 * s),
            Text(
              'YouTube',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19 * s,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
          ],
        );

      case 'netflix':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _logoAsset('assets/icons/logo_netflix.png', 22 * s, 28 * s),
            SizedBox(width: 7 * s),
            Text(
              'NETFLIX',
              style: TextStyle(
                color: const Color(0xFFE50914),
                fontSize: 21 * s,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.8,
              ),
            ),
          ],
        );

      case 'disney_hotstar':
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: Size(88 * s, 16 * s),
              painter: const _DisneyArcPainterV8(),
            ),
            Transform.translate(
              offset: Offset(0, -3 * s),
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Disney',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21 * s,
                        fontWeight: FontWeight.w800,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    TextSpan(
                      text: '+',
                      style: TextStyle(
                        color: const Color(0xFF7DD3FC),
                        fontSize: 23 * s,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

      case 'ais_play':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CustomPaint(
              size: Size(24 * s, 24 * s),
              painter: const _AisPlayTrianglePainterV8(),
            ),
            SizedBox(width: 7 * s),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'AIS ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19 * s,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextSpan(
                    text: 'PLAY',
                    style: TextStyle(
                      color: const Color(0xFFA3E635),
                      fontSize: 19 * s,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      case 'monomax':
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(2 * s),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4 * s),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _monoCell('M', const Color(0xFFEA580C), Colors.white, s),
                      _monoCell('O', const Color(0xFF111827), Colors.white, s),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _monoCell('N', const Color(0xFF111827), Colors.white, s),
                      _monoCell('O', const Color(0xFFEA580C), Colors.white, s),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 3 * s),
            Text(
              'MAX',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14 * s,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.2,
              ),
            ),
          ],
        );

      case 'oned':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '1ne',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22 * s,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.6,
              ),
            ),
            SizedBox(width: 2 * s),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFACC15),
                  Color(0xFFFB7185),
                  Color(0xFF38BDF8),
                  Color(0xFF4ADE80),
                ],
              ).createShader(bounds),
              child: Text(
                'D',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24 * s,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        );

      case 'prime_video':
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'prime ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18 * s,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextSpan(
                    text: 'video',
                    style: TextStyle(
                      color: const Color(0xFFD6F3FF),
                      fontSize: 18 * s,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 2 * s),
            CustomPaint(
              size: Size(68 * s, 10 * s),
              painter: const _PrimeSmilePainterV8(),
            ),
          ],
        );
    }

    final brandColor = Color(app.brandColorHex);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30 * s,
          height: 30 * s,
          decoration: BoxDecoration(
            color: brandColor.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(9 * s),
            border: Border.all(color: brandColor.withValues(alpha: 0.55)),
          ),
          child: Icon(Icons.live_tv_rounded, color: Colors.white, size: 17 * s),
        ),
        SizedBox(width: 8 * s),
        Text(
          app.label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 16 * s,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _monoCell(String ch, Color bg, Color fg, double s) {
    return Container(
      width: 15 * s,
      height: 14 * s,
      alignment: Alignment.center,
      color: bg,
      child: Text(
        ch,
        style: TextStyle(
          color: fg,
          fontSize: 10.5 * s,
          fontWeight: FontWeight.w900,
          height: 1.0,
        ),
      ),
    );
  }
}

class _AisPlayTrianglePainterV8 extends CustomPainter {
  const _AisPlayTrianglePainterV8();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.12, size.height * 0.10)
      ..lineTo(size.width * 0.92, size.height * 0.50)
      ..lineTo(size.width * 0.12, size.height * 0.90)
      ..close();
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFA3E635), Color(0xFFFACC15), Color(0xFFEC4899)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DisneyArcPainterV8 extends CustomPainter {
  const _DisneyArcPainterV8();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x33FFFFFF), Color(0xFFFFFFFF), Color(0xFF7DD3FC)],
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

class _PrimeSmilePainterV8 extends CustomPainter {
  const _PrimeSmilePainterV8();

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

class AppShortcutsGridV8 extends StatelessWidget {
  const AppShortcutsGridV8({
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
            childAspectRatio: 2.05,
          ),
          itemBuilder: (context, index) {
            final app = shortcuts[index];
            final isActive = activePackage != null && activePackage == app.packageName;
            return AppGlassCardV8(
              cardKey: Key('btn_shortcut_v8_$index'),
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
