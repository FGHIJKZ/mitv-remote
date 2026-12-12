import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/update_checker_v18.dart';
import '../../state/remote_controller_v13.dart';
import '../../theme/app_theme_v2.dart';

class UpdateDialogV13 extends StatelessWidget {
  const UpdateDialogV13({
    super.key,
    required this.controller,
    required this.update,
    required this.onLater,
  });

  final RemoteControllerV13 controller;
  final AppUpdateInfoV18 update;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final downloading = controller.isDownloadingUpdate;
        final progress = controller.updateDownloadProgress.clamp(0.0, 1.0);
        final pct = (progress * 100).round();
        final err = controller.updateDownloadError;

        return Dialog(
          key: const Key('dialog_update_v12'),
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1D1B28),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.55),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 4,
                      decoration: BoxDecoration(gradient: tokens.accentGradient),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(13),
                                  child: Image.asset(
                                    'assets/icons/app_icon_v18.jpg',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      color: tokens.controlFill,
                                      child: Icon(
                                        Icons.settings_remote_rounded,
                                        color: tokens.cyanGlow,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'รีโมททีวี v${update.versionName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 18,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF2B283A),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            'v${UpdateCheckerV18.currentVersionName} → v${update.versionName}',
                                            style: const TextStyle(
                                              color: Color(0xFFD6D8E8),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE11D48),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            'มีเวอร์ชันใหม่',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            constraints: const BoxConstraints(maxHeight: 190),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF13111C),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                            ),
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'สิ่งใหม่ในเวอร์ชันนี้',
                                    style: TextStyle(
                                      color: tokens.mutedText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    update.notes.isNotEmpty
                                        ? update.notes
                                        : 'ปรับปรุงประสิทธิภาพและความเสถียรโดยรวมของแอป',
                                    style: const TextStyle(
                                      color: Color(0xFFE6E8F2),
                                      fontSize: 14,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (downloading) ...[
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  pct >= 100
                                      ? 'ดาวน์โหลดเสร็จแล้ว กำลังเปิดหน้าติดตั้ง...'
                                      : 'กำลังดาวน์โหลดอัปเดต...',
                                  style: TextStyle(color: tokens.cyanGlow, fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '$pct%',
                                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                key: const Key('progress_update_v12'),
                                value: progress > 0 ? progress : null,
                                minHeight: 7,
                                backgroundColor: const Color(0xFF2B283A),
                                valueColor: AlwaysStoppedAnimation<Color>(tokens.cyanGlow),
                              ),
                            ),
                          ],
                          if (err != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              err,
                              style: TextStyle(color: tokens.powerRed, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 48,
                            child: FilledButton.icon(
                              key: const Key('btn_update_download_v12'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFF3F4F6),
                                foregroundColor: const Color(0xFF11131A),
                                disabledBackgroundColor: const Color(0xFF3A384A),
                                disabledForegroundColor: Colors.white70,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                              onPressed: downloading
                                  ? null
                                  : () {
                                      HapticFeedback.mediumImpact();
                                      controller.downloadAndInstallUpdate();
                                    },
                              icon: Icon(
                                downloading ? Icons.downloading_rounded : Icons.download_rounded,
                                size: 20,
                              ),
                              label: Text(
                                downloading
                                    ? 'กำลังดาวน์โหลด $pct%'
                                    : (err != null ? 'ลองดาวน์โหลดอีกครั้ง' : 'ดาวน์โหลดและติดตั้งเลย'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              key: const Key('btn_update_later_v12'),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: const Color(0xFF2B2938),
                                foregroundColor: Colors.white,
                                side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                              ),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                onLater();
                              },
                              child: const Text('ไว้ทีหลัง'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
