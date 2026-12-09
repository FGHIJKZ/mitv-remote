import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class AppGlassCardV9 extends StatefulWidget {
  const AppGlassCardV9({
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
  State<AppGlassCardV9> createState() => _AppGlassCardV9State();
}

class _AppGlassCardV9State extends State<AppGlassCardV9> {
  bool _pressed = false;

  static Color _matteTintFor(AppShortcutV2 app) => switch (app.id) {
        'seemoviethai' => const Color(0xFF9C4221),
        'smarttube' => const Color(0xFF881337),
        'playstore' || 'play_store' => const Color(0xFF1E3A5F),
        'yamby' => const Color(0xFF581C87),
        _ => Color(app.brandColorHex),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final tint = _matteTintFor(widget.app);
    const radius = 18.0;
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
                    Color.lerp(const Color(0xFF1D1A2D), tint, isActive ? 0.44 : 0.32)!,
                    Color.lerp(const Color(0xFF1A1728), tint, 0.18)!,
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Center(
                    child: _MainBrandLockupV9(app: widget.app),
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

class _MainBrandLockupV9 extends StatelessWidget {
  const _MainBrandLockupV9({required this.app});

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
    if (app.id == 'seemoviethai') {
      return Image.asset(
        'assets/icons/logo_seemoviethai.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => const Text(
          'SEEMOVIEthai',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: switch (app.id) {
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

class AppShortcutsGridV9 extends StatelessWidget {
  const AppShortcutsGridV9({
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
            childAspectRatio: 2.25,
          ),
          itemBuilder: (context, index) {
            final app = shortcuts[index];
            final isActive = activePackage != null && activePackage == app.packageName;
            return AppGlassCardV9(
              cardKey: Key('btn_shortcut_v9_$index'),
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
