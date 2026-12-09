import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class AppGlassCardV3 extends StatelessWidget {
  const AppGlassCardV3({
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
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final brandColor = Color(app.brandColorHex);
    final radius = compact ? 16.0 : 18.0;

    return Semantics(
      button: true,
      label: 'เปิด ${app.label}',
      child: Container(
        padding: EdgeInsets.all(isActive ? 1.5 : 1),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: isActive ? tokens.accentGradient : null,
          border: isActive ? null : Border.all(color: tokens.glassBorder),
          boxShadow: [
            BoxShadow(
              color: (isActive ? tokens.cyanGlow : brandColor).withValues(alpha: isActive ? 0.30 : 0.14),
              blurRadius: isActive ? 16 : 10,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(radius - 1.5),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  brandColor.withValues(alpha: 0.24),
                  const Color(0xFF1A1732),
                  brandColor.withValues(alpha: 0.12),
                ],
              ),
            ),
            child: InkWell(
              key: cardKey,
              onTap: () {
                HapticFeedback.selectionClick();
                onTap();
              },
              onLongPress: onLongPress == null
                  ? null
                  : () {
                      HapticFeedback.mediumImpact();
                      onLongPress!();
                    },
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12, vertical: 8),
                child: Center(
                  child: _CardBrandContentV3(app: app, compact: compact),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardBrandContentV3 extends StatelessWidget {
  const _CardBrandContentV3({required this.app, required this.compact});

  final AppShortcutV2 app;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final brandColor = Color(app.brandColorHex);

    if (app.id == 'netflix') {
      return Text(
        'NETFLIX',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: const Color(0xFFE50914),
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
            ),
      );
    }

    if (app.assetPath != null) {
      final iconSize = compact ? 26.0 : 32.0;
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              app.assetPath!,
              width: iconSize,
              height: iconSize,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(Icons.tv_rounded, color: brandColor, size: iconSize),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              app.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (compact
                      ? Theme.of(context).textTheme.labelLarge
                      : Theme.of(context).textTheme.titleSmall)
                  ?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    }

    final Widget emblem = switch (app.id) {
      'youtube' => Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFFF0033),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 16),
        ),
      'disney_hotstar' => const Icon(Icons.auto_awesome_rounded, color: Color(0xFF60A5FA), size: 22),
      'prime_video' => const Icon(Icons.play_circle_filled_rounded, color: Color(0xFF00A8E1), size: 22),
      _ => Icon(Icons.tv_rounded, color: brandColor, size: 22),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        emblem,
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            app.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (compact
                    ? Theme.of(context).textTheme.labelLarge
                    : Theme.of(context).textTheme.titleSmall)
                ?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class AppShortcutsGridV3 extends StatelessWidget {
  const AppShortcutsGridV3({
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
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.25,
          ),
          itemBuilder: (context, index) {
            final app = shortcuts[index];
            final isActive = activePackage != null && activePackage == app.packageName;
            return AppGlassCardV3(
              cardKey: Key('btn_shortcut_v3_$index'),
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
