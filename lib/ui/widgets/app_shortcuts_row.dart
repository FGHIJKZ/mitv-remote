import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut.dart';
import '../../theme/app_theme.dart';

IconData _iconForKey(String key) {
  switch (key) {
    case 'play_circle':
      return Icons.play_circle_filled_rounded;
    case 'movie':
      return Icons.movie_creation_rounded;
    case 'auto_awesome':
      return Icons.auto_awesome_rounded;
    case 'smart_display':
      return Icons.smart_display_rounded;
    case 'live_tv':
      return Icons.live_tv_rounded;
    case 'ondemand_video':
      return Icons.ondemand_video_rounded;
    case 'tv':
      return Icons.tv_rounded;
    case 'music_note':
      return Icons.music_note_rounded;
    default:
      return Icons.apps_rounded;
  }
}

class AppShortcutsRow extends StatelessWidget {
  const AppShortcutsRow({
    super.key,
    required this.shortcuts,
    required this.onLaunch,
    required this.onCustomize,
  });

  final List<AppShortcut> shortcuts;
  final ValueChanged<AppShortcut> onLaunch;
  final void Function(int index, AppShortcut current) onCustomize;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'ทางลัดแอปหลัก',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: tokens.mutedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'กดค้างเพื่อเปลี่ยน',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: textTheme.labelSmall?.copyWith(color: tokens.mutedText),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: List.generate(shortcuts.length, (i) {
            final app = shortcuts[i];
            final brandColor = Color(app.brandColorHex);
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < shortcuts.length - 1 ? 8 : 0),
                child: Semantics(
                  button: true,
                  label: 'เปิด ${app.label}',
                  child: Material(
                    color: tokens.controlSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: tokens.controlBorder),
                    ),
                    child: InkWell(
                      key: Key('btn_shortcut_$i'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onLaunch(app);
                      },
                      onLongPress: () {
                        HapticFeedback.mediumImpact();
                        onCustomize(i, app);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 60, minWidth: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: brandColor.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  _iconForKey(app.iconKey),
                                  size: 18,
                                  color: brandColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                app.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
