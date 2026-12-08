import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../theme/app_theme_v2.dart';

class AppShortcutsGridV2 extends StatelessWidget {
  const AppShortcutsGridV2({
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
            childAspectRatio: 2.35,
          ),
          itemBuilder: (context, index) {
            final app = shortcuts[index];
            final isActive = activePackage != null && activePackage == app.packageName;
            final brandColor = Color(app.brandColorHex);

            return Semantics(
              button: true,
              label: 'เปิด ${app.label}',
              child: Container(
                padding: EdgeInsets.all(isActive ? 1.5 : 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: isActive ? tokens.accentGradient : null,
                  border: isActive ? null : Border.all(color: tokens.glassBorder),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: tokens.purpleGlow.withValues(alpha: 0.28),
                            blurRadius: 14,
                          ),
                        ]
                      : null,
                ),
                child: Material(
                  color: tokens.controlFill,
                  borderRadius: BorderRadius.circular(16.5),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: Key('btn_shortcut_v2_$index'),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onLaunch(app);
                    },
                    onLongPress: () {
                      HapticFeedback.mediumImpact();
                      onCustomize(index, app);
                    },
                    child: app.assetPath != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                app.assetPath!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _FallbackAppTile(
                                  label: app.label,
                                  color: brandColor,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                left: 0,
                                right: 0,
                                child: Container(
                                  height: 18,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.35),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : _FallbackAppTile(label: app.label, color: brandColor),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _FallbackAppTile extends StatelessWidget {
  const _FallbackAppTile({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.tv_rounded, color: color, size: 22),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
