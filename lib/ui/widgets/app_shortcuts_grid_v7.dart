import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class AppGlassCardV7 extends StatefulWidget {
  const AppGlassCardV7({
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
  State<AppGlassCardV7> createState() => _AppGlassCardV7State();
}

class _AppGlassCardV7State extends State<AppGlassCardV7> {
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
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 8 : 12,
                    vertical: widget.compact ? 6 : 8,
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _VectorBrandLockupV7(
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

class _VectorBrandLockupV7 extends StatelessWidget {
  const _VectorBrandLockupV7({required this.app, required this.compact});

  final AppShortcutV2 app;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = compact ? 0.85 : 1.0;

    switch (app.id) {
      case 'seemoviethai':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CustomPaint(
              size: Size(42 * s, 42 * s),
              painter: const _SeeMovieEmblemPainter(),
            ),
            SizedBox(width: 8 * s),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: 'SEEMOVIE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.5 * s,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
                      ),
                      TextSpan(
                        text: 'thai',
                        style: TextStyle(
                          color: const Color(0xFFF3C668),
                          fontSize: 15.5 * s,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 3 * s),
                Container(
                  width: 96 * s,
                  height: 2.2 * s,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0x00EF4444),
                        Color(0xFFFF3B30),
                        Color(0xFFFFFFFF),
                        Color(0xFFFF3B30),
                        Color(0x00EF4444),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

      case 'smarttube':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CustomPaint(
              size: Size(42 * s, 34 * s),
              painter: const _SmartTubeTvPainter(),
            ),
            SizedBox(width: 10 * s),
            Text(
              'SmartTube',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17.5 * s,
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
            CustomPaint(
              size: Size(28 * s, 31 * s),
              painter: const _PlayStoreTrianglePainter(),
            ),
            SizedBox(width: 10 * s),
            Text(
              'Play Store',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17.5 * s,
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
            CustomPaint(
              size: Size(36 * s, 34 * s),
              painter: const _YambyEmblemPainter(),
            ),
            SizedBox(width: 10 * s),
            Text(
              'YAMBY',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18.5 * s,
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
            Container(
              width: 34 * s,
              height: 24 * s,
              decoration: BoxDecoration(
                color: const Color(0xFFFF0000),
                borderRadius: BorderRadius.circular(6.5 * s),
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 19 * s,
              ),
            ),
            SizedBox(width: 7 * s),
            Text(
              'YouTube',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20 * s,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
          ],
        );

      case 'netflix':
        return Text(
          'NETFLIX',
          style: TextStyle(
            color: const Color(0xFFE50914),
            fontSize: 24 * s,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.0,
          ),
        );

      case 'disney_hotstar':
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: Size(88 * s, 16 * s),
              painter: const _DisneyArcPainterV7(),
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
              painter: const _AisPlayTrianglePainter(),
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
              painter: const _PrimeSmilePainterV7(),
            ),
          ],
        );
    }

    // Custom user-added app shortcut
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

class _SeeMovieEmblemPainter extends CustomPainter {
  const _SeeMovieEmblemPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;

    // Outer metallic gold shutter ring
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFFFDE68A),
          Color(0xFFD99B38),
          Color(0xFF925E18),
          Color(0xFFFCD34D),
          Color(0xFFB47824),
          Color(0xFFFDE68A),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r))
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.13;
    canvas.drawCircle(c, r * 0.84, ringPaint);

    // Subtle thin orbital accent ring
    final orbitPaint = Paint()
      ..color = const Color(0xFFFDE68A).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: size.width * 0.96, height: size.height * 0.62),
      orbitPaint,
    );
    canvas.restore();

    // Inner dark backing circle
    canvas.drawCircle(c, r * 0.72, Paint()..color = const Color(0xFF1A0D0D));

    // Glossy 3D red play triangle
    final tri = Path()
      ..moveTo(c.dx - r * 0.28, c.dy - r * 0.44)
      ..lineTo(c.dx + r * 0.50, c.dy)
      ..lineTo(c.dx - r * 0.28, c.dy + r * 0.44)
      ..close();
    final redPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFF3B30), Color(0xFFB91C1C), Color(0xFF7F1D1D)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawPath(tri, redPaint);

    // Specular triangle edge highlight
    canvas.drawPath(
      tri,
      Paint()
        ..color = const Color(0xFFFFA8A8).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SmartTubeTvPainter extends CustomPainter {
  const _SmartTubeTvPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final red = Paint()..color = const Color(0xFFFF1E1E);
    // TV screen body
    final tvRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.78),
      Radius.circular(size.height * 0.18),
    );
    canvas.drawRRect(tvRect, red);

    // TV stand bar
    final standRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.18, size.height * 0.87, size.width * 0.64, size.height * 0.13),
      Radius.circular(size.height * 0.065),
    );
    canvas.drawRRect(standRect, red);

    // Bold white 'S' centered inside TV
    final tp = TextPainter(
      text: TextSpan(
        text: 'S',
        style: TextStyle(
          color: Colors.white,
          fontSize: size.height * 0.58,
          fontWeight: FontWeight.w800,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(
        (size.width - tp.width) / 2,
        (size.height * 0.78 - tp.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PlayStoreTrianglePainter extends CustomPainter {
  const _PlayStoreTrianglePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final topLeft = Offset(w * 0.04, h * 0.04);
    final botLeft = Offset(w * 0.04, h * 0.96);
    final tip = Offset(w * 0.96, h * 0.50);
    final mid = Offset(w * 0.56, h * 0.50);
    final upperMid = Offset(w * 0.72, h * 0.36);
    final lowerMid = Offset(w * 0.72, h * 0.64);

    canvas.save();
    final clip = Path()
      ..moveTo(topLeft.dx, topLeft.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(botLeft.dx, botLeft.dy)
      ..close();
    canvas.clipPath(clip);

    // Cyan-blue left facet
    canvas.drawPath(
      Path()
        ..moveTo(topLeft.dx, topLeft.dy)
        ..lineTo(mid.dx, mid.dy)
        ..lineTo(botLeft.dx, botLeft.dy)
        ..close(),
      Paint()..color = const Color(0xFF00C6FF),
    );
    // Green top facet
    canvas.drawPath(
      Path()
        ..moveTo(topLeft.dx, topLeft.dy)
        ..lineTo(upperMid.dx, upperMid.dy)
        ..lineTo(mid.dx, mid.dy)
        ..close(),
      Paint()..color = const Color(0xFF00E676),
    );
    // Red bottom facet
    canvas.drawPath(
      Path()
        ..moveTo(botLeft.dx, botLeft.dy)
        ..lineTo(mid.dx, mid.dy)
        ..lineTo(lowerMid.dx, lowerMid.dy)
        ..close(),
      Paint()..color = const Color(0xFFFF3A44),
    );
    // Yellow right tip facet
    canvas.drawPath(
      Path()
        ..moveTo(upperMid.dx, upperMid.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(lowerMid.dx, lowerMid.dy)
        ..lineTo(mid.dx, mid.dy)
        ..close(),
      Paint()..color = const Color(0xFFFFD000),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _YambyEmblemPainter extends CustomPainter {
  const _YambyEmblemPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Back gradient rounded play shape (orange -> magenta -> purple)
    final back = Path()
      ..moveTo(w * 0.20, h * 0.06)
      ..lineTo(w * 0.96, h * 0.50)
      ..lineTo(w * 0.20, h * 0.94)
      ..quadraticBezierTo(w * 0.08, h * 0.96, w * 0.08, h * 0.82)
      ..lineTo(w * 0.08, h * 0.18)
      ..quadraticBezierTo(w * 0.08, h * 0.04, w * 0.20, h * 0.06)
      ..close();
    canvas.drawPath(
      back,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFB020),
            Color(0xFFEC4899),
            Color(0xFF9333EA),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Front overlapping pink play triangle
    final front = Path()
      ..moveTo(w * 0.10, h * 0.16)
      ..lineTo(w * 0.68, h * 0.50)
      ..lineTo(w * 0.10, h * 0.84)
      ..quadraticBezierTo(0, h * 0.86, 0, h * 0.74)
      ..lineTo(0, h * 0.26)
      ..quadraticBezierTo(0, h * 0.14, w * 0.10, h * 0.16)
      ..close();
    canvas.drawPath(front, Paint()..color = const Color(0xFFFF66CC));

    // Signature yellow dot near tip
    canvas.drawCircle(
      Offset(w * 0.80, h * 0.50),
      math.max(2.0, w * 0.065),
      Paint()..color = const Color(0xFFFACC15),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AisPlayTrianglePainter extends CustomPainter {
  const _AisPlayTrianglePainter();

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

class _DisneyArcPainterV7 extends CustomPainter {
  const _DisneyArcPainterV7();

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

class _PrimeSmilePainterV7 extends CustomPainter {
  const _PrimeSmilePainterV7();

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

class AppShortcutsGridV7 extends StatelessWidget {
  const AppShortcutsGridV7({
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
            return AppGlassCardV7(
              cardKey: Key('btn_shortcut_v7_$index'),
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
