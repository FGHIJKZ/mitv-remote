import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class _EllipticalGlowTransform extends GradientTransform {
  const _EllipticalGlowTransform({this.scaleX = 1.38});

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

class AppGlassCardV16 extends StatefulWidget {
  const AppGlassCardV16({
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
  State<AppGlassCardV16> createState() => _AppGlassCardV16State();
}

class _AppGlassCardV16State extends State<AppGlassCardV16> {
  bool _pressed = false;

  static Color _glowColorFor(AppShortcutV2 app) => switch (app.id) {
        'smarttube' => const Color(0xFF9E1F36),
        'netflix' => const Color(0xFFA61B2B),
        'disney_hotstar' => const Color(0xFF365599),
        'playstore' || 'play_store' => const Color(0xFF2F5E9E),
        'oned' => const Color(0xFF7B4EC4),
        'yamby' => const Color(0xFF8348B8),
        'monomax' => const Color(0xFFD47A42),
        'seemoviethai' => const Color(0xFFB86B3D),
        'ais_play' => const Color(0xFF6E7D63),
        'iqiyi' => const Color(0xFF248F4E),
        'wetv' => const Color(0xFF1E88B8),
        'viu' => const Color(0xFFC49223),
        _ => Color(app.brandColorHex),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final glowColor = _glowColorFor(widget.app);
    const radius = 18.0;
    final isActive = widget.isActive;
    final isDropTarget = widget.isDropTarget;
    final borderThickness = (isActive || isDropTarget) ? 2.0 : 1.0;

    // Dark Glassmorphism: translucent dark frosted base matching active theme + muted brand radial glow.
    final cardBase = tokens.controlFill.withValues(alpha: isActive ? 0.78 : 0.66);
    final ambientGlow = RadialGradient(
      center: const Alignment(0, -0.02),
      radius: 0.90,
      transform: const _EllipticalGlowTransform(scaleX: 1.38),
      colors: [
        glowColor.withValues(alpha: isActive ? 0.72 : 0.38),
        glowColor.withValues(alpha: isActive ? 0.42 : 0.18),
        glowColor.withValues(alpha: isActive ? 0.16 : 0.04),
      ],
      stops: const [0.0, 0.56, 1.0],
    );

    final innerRadius = BorderRadius.circular(radius - borderThickness);

    final cardBody = ClipRRect(
      borderRadius: innerRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cardBase,
          borderRadius: innerRadius,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: ambientGlow,
            borderRadius: innerRadius,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: widget.cardKey,
              borderRadius: innerRadius,
              splashColor: glowColor.withValues(alpha: 0.30),
              highlightColor: Colors.white.withValues(alpha: 0.07),
              onHighlightChanged: (v) {
                if (_pressed != v) setState(() => _pressed = v);
              },
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onTap();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                child: Center(
                  child: _BrandLockupV16(app: widget.app),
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
        scale: _pressed ? 0.95 : (isDropTarget ? 1.03 : 1.0),
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: Container(
          padding: EdgeInsets.all(borderThickness),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: isDropTarget
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF4BE8FF), Color(0xFF63F5D0)],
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
                    : null,
            border: (isActive || isDropTarget)
                ? null
                : Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 1.0,
                  ),
            boxShadow: (isActive || isDropTarget)
                ? [
                    BoxShadow(
                      color: tokens.cyanGlow.withValues(alpha: isDropTarget ? 0.45 : 0.36),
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
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: cardBody,
        ),
      ),
    );
  }
}

class _BrandLockupV16 extends StatelessWidget {
  const _BrandLockupV16({required this.app});

  static const double _iconW = 24.0;
  static const double _iconH = 22.0;
  static const double _fontSize = 14.0;

  final AppShortcutV2 app;

  Widget _smallIcon(String asset) {
    return SizedBox(
      width: _iconW,
      height: _iconH,
      child: Center(
        child: Image.asset(
          asset,
          width: _iconW,
          height: _iconH,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, _, _) => const Icon(Icons.tv_rounded, color: Colors.white, size: 18),
        ),
      ),
    );
  }

  Widget _wordmarkLogo(String asset, {double maxHeight = 28, double maxWidth = 92}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: maxWidth),
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => Text(
          app.label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: _fontSize,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _customAppLockup() {
    final localPath = app.localIconPath;
    final hasFile = localPath != null && localPath.isNotEmpty && File(localPath).existsSync();
    final initial = app.label.trim().isNotEmpty ? app.label.trim()[0].toUpperCase() : 'T';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasFile)
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.file(
              File(localPath),
              width: _iconW,
              height: _iconH,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, _, _) => _monogramBadge(initial),
            ),
          )
        else
          _monogramBadge(initial),
        const SizedBox(width: 6),
        Text(
          app.label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: _fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _monogramBadge(String initial) {
    return Container(
      width: _iconH,
      height: _iconH,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color(app.brandColorHex).withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Color(app.brandColorHex).withValues(alpha: 0.65)),
      ),
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (app.localIconPath != null && app.localIconPath!.isNotEmpty) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: _customAppLockup(),
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: switch (app.id) {
        'seemoviethai' => Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _smallIcon('assets/icons/logo_seemoviethai_icon.png'),
              const SizedBox(width: 5),
              Image.asset(
                'assets/icons/logo_seemoviethai_wordmark.png',
                height: 15.5,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) => const Text(
                  'SEEMOVIEthai',
                  style: TextStyle(color: Colors.white, fontSize: _fontSize, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        'smarttube' => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _smallIcon('assets/icons/logo_smarttube.png'),
              const SizedBox(width: 5),
              const Text(
                'SmartTube',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _fontSize,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        'playstore' || 'play_store' => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _smallIcon('assets/icons/logo_playstore.png'),
              const SizedBox(width: 5),
              const Text(
                'Play Store',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _fontSize,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        'yamby' => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _smallIcon('assets/icons/logo_yamby.png'),
              const SizedBox(width: 5),
              const Text(
                'YAMBY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _fontSize,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        'netflix' => _wordmarkLogo('assets/icons/logo_netflix.png', maxHeight: 24, maxWidth: 86),
        'disney_hotstar' => _wordmarkLogo('assets/icons/logo_disney.png', maxHeight: 36, maxWidth: 84),
        'iqiyi' => _wordmarkLogo('assets/icons/logo_iqiyi.png', maxHeight: 24, maxWidth: 82),
        'wetv' => _wordmarkLogo('assets/icons/logo_wetv.png', maxHeight: 24, maxWidth: 88),
        'ais_play' => _wordmarkLogo('assets/icons/logo_aisplay.png', maxHeight: 22, maxWidth: 92),
        'monomax' => _wordmarkLogo('assets/icons/logo_monomax.png', maxHeight: 26, maxWidth: 92),
        'oned' => _wordmarkLogo('assets/icons/logo_oned.png', maxHeight: 28, maxWidth: 84),
        'viu' => _wordmarkLogo('assets/icons/logo_viu.png', maxHeight: 28, maxWidth: 80),
        _ => _customAppLockup(),
      },
    );
  }
}

class AppShortcutsGridV16 extends StatefulWidget {
  const AppShortcutsGridV16({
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
  State<AppShortcutsGridV16> createState() => _AppShortcutsGridV16State();
}

class _AppShortcutsGridV16State extends State<AppShortcutsGridV16> {
  static const int _itemsPerPage = 6;
  static const double _spacing = 8.0;
  static const double _aspectRatio = 1.72;

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final textTheme = Theme.of(context).textTheme;
    final pageCount = (widget.shortcuts.length / _itemsPerPage).ceil().clamp(1, 4);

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
                'ปัดซ้าย-ขวา • กดค้างลากสลับ',
                style: textTheme.labelSmall?.copyWith(color: tokens.mutedText),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final tileWidth = (constraints.maxWidth - _spacing * 2) / 3;
            final tileHeight = tileWidth / _aspectRatio;
            final gridHeight = tileHeight * 2 + _spacing + 2;

            return SizedBox(
              height: gridHeight,
              child: PageView.builder(
                key: const Key('app_shortcuts_pager_v16'),
                controller: _pageController,
                itemCount: pageCount,
                onPageChanged: (p) {
                  if (_currentPage != p) setState(() => _currentPage = p);
                },
                itemBuilder: (context, pageIndex) {
                  final start = pageIndex * _itemsPerPage;
                  final end = (start + _itemsPerPage).clamp(0, widget.shortcuts.length);
                  final pageItems = widget.shortcuts.sublist(start, end);

                  return GridView.builder(
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: pageItems.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: _spacing,
                      crossAxisSpacing: _spacing,
                      childAspectRatio: _aspectRatio,
                    ),
                    itemBuilder: (context, localIndex) {
                      final globalIndex = start + localIndex;
                      final app = pageItems[localIndex];
                      final isActive = widget.activePackage != null &&
                          widget.activePackage == app.packageName;

                      return DragTarget<int>(
                        onWillAcceptWithDetails: (details) => details.data != globalIndex,
                        onAcceptWithDetails: (details) {
                          HapticFeedback.lightImpact();
                          widget.onSwap(details.data, globalIndex);
                        },
                        builder: (context, candidateData, _) {
                          final isHovered = candidateData.isNotEmpty;
                          final card = AppGlassCardV16(
                            cardKey: Key('btn_shortcut_v16_$globalIndex'),
                            app: app,
                            isActive: isActive,
                            isDropTarget: isHovered,
                            onTap: () => widget.onLaunch(app),
                          );
                          return LongPressDraggable<int>(
                            data: globalIndex,
                            hapticFeedbackOnStart: true,
                            onDragStarted: () => HapticFeedback.mediumImpact(),
                            feedback: Material(
                              color: Colors.transparent,
                              child: Transform.scale(
                                scale: 1.05,
                                child: SizedBox(
                                  width: tileWidth,
                                  height: tileHeight,
                                  child: AppGlassCardV16(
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
            );
          },
        ),
        if (pageCount > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(pageCount, (i) {
              final active = i == _currentPage;
              return GestureDetector(
                onTap: () => _pageController.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 18 : 6,
                  height: 5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: active ? tokens.cyanGlow : tokens.mutedText.withValues(alpha: 0.35),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}
