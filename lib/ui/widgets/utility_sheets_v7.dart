import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../models/app_shortcut_v6.dart';
import '../../protocol/remote_codec_v4.dart';
import '../../services/update_checker_v7.dart';
import '../../state/remote_controller_v7.dart';
import '../../theme/app_theme_v2.dart';
import 'app_shortcuts_grid_v7.dart';

class QuickToolsSheetV7 extends StatelessWidget {
  const QuickToolsSheetV7({super.key, required this.controller});

  final RemoteControllerV7 controller;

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
                      'v${UpdateCheckerV7.currentVersionName}',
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
                        selected: controller.controlMode == ControlModeV7.wifi,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          controller.setControlMode(ControlModeV7.wifi);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('โหมดอินฟราเรด (IR)'),
                        selected: controller.controlMode == ControlModeV7.ir,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          controller.setControlMode(ControlModeV7.ir);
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
                          controller.sendKey(RemoteKeyCodeV4.channelUp);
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
                          controller.sendKey(RemoteKeyCodeV4.channelDown);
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
                          controller.sendKey(RemoteKeyCodeV4.tvInput);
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
                      return _NumBtnV7(
                        label: 'ลบ',
                        color: tokens.controlFill,
                        onTap: () => controller.sendBackspace(),
                      );
                    }
                    if (d == -2) {
                      return _NumBtnV7(
                        label: 'ตกลง',
                        color: tokens.cyanGlow.withValues(alpha: 0.25),
                        onTap: () => controller.sendKey(RemoteKeyCodeV4.dpadCenter),
                      );
                    }
                    return _NumBtnV7(
                      label: '$d',
                      color: tokens.controlFill,
                      onTap: () => controller.sendKey(RemoteKeyCodeV4.digitKeyCode(d)!),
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

class _NumBtnV7 extends StatelessWidget {
  const _NumBtnV7({required this.label, required this.color, required this.onTap});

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

class AppShortcutPickerSheetV7 extends StatefulWidget {
  const AppShortcutPickerSheetV7({
    super.key,
    required this.slotIndex,
    required this.current,
    required this.onSelected,
  });

  final int slotIndex;
  final AppShortcutV2 current;
  final ValueChanged<AppShortcutV2> onSelected;

  @override
  State<AppShortcutPickerSheetV7> createState() => _AppShortcutPickerSheetV7State();
}

class _AppShortcutPickerSheetV7State extends State<AppShortcutPickerSheetV7> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _urlCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'เลือกแอปสำหรับช่องที่ ${widget.slotIndex + 1}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: AppShortcutV6.presets.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.15,
              ),
              itemBuilder: (context, index) {
                final preset = AppShortcutV6.presets[index];
                return AppGlassCardV7(
                  cardKey: Key('btn_backup_app_v7_$index'),
                  app: preset,
                  isActive: preset.id == widget.current.id,
                  compact: true,
                  onTap: () {
                    widget.onSelected(preset);
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
            const Divider(height: 24),
            Text('หรือใส่ลิงก์เว็บแอปเอง', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'ชื่อปุ่ม',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _urlCtrl,
              decoration: const InputDecoration(
                labelText: 'ลิงก์ (เช่น https://www.youtube.com)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () {
                HapticFeedback.mediumImpact();
                final name = _nameCtrl.text.trim();
                final url = _urlCtrl.text.trim();
                if (name.isEmpty || url.isEmpty) return;
                widget.onSelected(
                  AppShortcutV2(
                    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                    label: name,
                    packageName: '',
                    launchStrategy: AppLaunchStrategy.appLink,
                    appLink: url,
                  ),
                );
                Navigator.of(context).pop();
              },
              child: const Text('บันทึก'),
            ),
          ],
        ),
      ),
    );
  }
}
