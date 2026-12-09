import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class AppGlassCardV6 extends StatefulWidget {
  const AppGlassCardV6({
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
  State<AppGlassCardV6> createState() => _AppGlassCardV6State();
}

class _AppGlassCardV6State extends State<AppGlassCardV6> {
  bool _pressed = false;

  static String? _fullArtworkFor(String id) => switch (id) {
        'seemoviethai' => 'assets/icons/card_seemoviethai_v5.png',
        'smarttube' => 'assets/icons/card_smarttube_v5.png',
        'playstore' || 'play_store' => 'assets/icons/card_playstore_v6.png',
        'yamby' => 'assets/icons/card_yamby_v6.png',
        'youtube' => 'assets/icons/card_youtube_v6.png',
        'netflix' => 'assets/icons/card_netflix_v6.png',
        'disney_hotstar' => 'assets/icons/card_disney_v6.png',
        'ais_play' => 'assets/icons/card_aisplay_v6.png',
        'monomax' => 'assets/icons/card_monomax_v6.png',
        'oned' => 'assets/icons/card_oned_v6.png',
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final brandColor = Color(widget.app.brandColorHex);
    final radius = widget.compact ? 16.0 : 20.0;
    final isActive = widget.isActive;
    final artworkAsset = _fullArtworkFor(widget.app.id);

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
                      color: Colors.black.withValues(alpha: 0.24),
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
                color: const Color(0xFF1D1A2D),
                gradient: RadialGradient(
                  center: const Alignment(0, -0.1),
                  radius: 1.15,
                  colors: [
                    brandColor.withValues(alpha: isActive ? 0.28 : 0.18),
                    const Color(0xFF1E1B2E),
                    const Color(0xFF171525),
                  ],
                  stops: const [0.0, 0.65, 1.0],
                ),
              ),
              child: InkWell(
                key: widget.cardKey,
                splashColor: brandColor.withValues(alpha: 0.20),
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
                child: artworkAsset != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            artworkAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Center(
                              child: _BackupBrandLogoV6(
                                app: widget.app,
                                compact: widget.compact,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.compact ? 10 : 14,
                          vertical: widget.compact ? 8 : 10,
                        ),
                        child: Center(
                          child: _BackupBrandLogoV6(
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
    );
  }
}

class _BackupBrandLogoV6 extends StatelessWidget {
  const _BackupBrandLogoV6({required this.app, required this.compact});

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
            letterSpacing: 1.8,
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
              painter: const _DisneyArcPainterV6(),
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
              painter: const _PrimeSmilePainterV6(),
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
          width: compact ? 26 : 32,
          height: compact ? 26 : 32,
          decoration: BoxDecoration(
            color: brandColor.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: brandColor.withValues(alpha: 0.50)),
          ),
          child: Icon(Icons.live_tv_rounded, color: Colors.white, size: compact ? 15 : 18),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            app.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _DisneyArcPainterV6 extends CustomPainter {
  const _DisneyArcPainterV6();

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

class _PrimeSmilePainterV6 extends CustomPainter {
  const _PrimeSmilePainterV6();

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

class AppShortcutsGridV6 extends StatelessWidget {
  const AppShortcutsGridV6({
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
            childAspectRatio: 2.15,
          ),
          itemBuilder: (context, index) {
            final app = shortcuts[index];
            final isActive = activePackage != null && activePackage == app.packageName;
            return AppGlassCardV6(
              cardKey: Key('btn_shortcut_v6_$index'),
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
