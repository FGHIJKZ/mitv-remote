import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/remote_codec_v2.dart';
import '../../services/update_checker_v3.dart';
import '../../state/remote_controller_v3.dart';
import '../../theme/app_theme_v2.dart';

class QuickToolsSheetV3 extends StatelessWidget {
  const QuickToolsSheetV3({super.key, required this.controller});

  final RemoteControllerV3 controller;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    const digits = [1, 2, 3, 4, 5, 6, 7, 8, 9, -1, 0, -2];

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'เครื่องมือเพิ่มเติม',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      'v${UpdateCheckerV3.currentVersionName}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: tokens.mutedText),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('โหมด Wi-Fi'),
                        selected: controller.controlMode == ControlModeV3.wifi,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          controller.setControlMode(ControlModeV3.wifi);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('โหมดอินฟราเรด (IR)'),
                        selected: controller.controlMode == ControlModeV3.ir,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          controller.setControlMode(ControlModeV3.ir);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          controller.sendKey(RemoteKeyCodeV2.channelUp);
                        },
                        icon: const Icon(Icons.keyboard_arrow_up_rounded),
                        label: const Text('ช่อง +'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          controller.sendKey(RemoteKeyCodeV2.channelDown);
                        },
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        label: const Text('ช่อง -'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          controller.sendKey(RemoteKeyCodeV2.tvInput);
                        },
                        icon: const Icon(Icons.input_rounded),
                        label: const Text('สัญญาณ'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('btn_check_update_v3'),
                  onPressed: controller.isCheckingUpdate
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          controller.checkForUpdates(silent: false);
                        },
                  icon: controller.isCheckingUpdate
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.system_update_rounded, size: 18),
                  label: Text(controller.isCheckingUpdate ? 'กำลังตรวจสอบอัปเดต…' : 'ตรวจสอบอัปเดต'),
                ),
                const SizedBox(height: 16),
                Text(
                  'แป้นตัวเลข',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: tokens.mutedText),
                ),
                const SizedBox(height: 8),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.3,
                  children: digits.map((d) {
                    if (d == -1) {
                      return _NumBtnV3(
                        label: 'ลบ',
                        color: tokens.controlFill,
                        onTap: () => controller.sendBackspace(),
                      );
                    }
                    if (d == -2) {
                      return _NumBtnV3(
                        label: 'ตกลง',
                        color: tokens.cyanGlow.withValues(alpha: 0.25),
                        onTap: () => controller.sendKey(RemoteKeyCodeV2.dpadCenter),
                      );
                    }
                    return _NumBtnV3(
                      label: '$d',
                      color: tokens.controlFill,
                      onTap: () => controller.sendKey(RemoteKeyCodeV2.digitKeyCode(d)!),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NumBtnV3 extends StatelessWidget {
  const _NumBtnV3({required this.label, required this.color, required this.onTap});

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Center(
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
