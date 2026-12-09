import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec_v4.dart';
import '../../services/update_checker_v10.dart';
import '../../state/remote_controller_v10.dart';
import '../../theme/app_theme_v2.dart';

class QuickToolsSheetV10 extends StatelessWidget {
  const QuickToolsSheetV10({super.key, required this.controller});

  final RemoteControllerV10 controller;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    const digits = [1, 2, 3, 4, 5, 6, 7, 8, 9, -1, 0, -2];

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'เครื่องมือเพิ่มเติม',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'v${UpdateCheckerV10.currentVersionName}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: tokens.mutedText),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('โหมด Wi-Fi')),
                        selected: controller.controlMode == ControlModeV10.wifi,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          controller.setControlMode(ControlModeV10.wifi);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('โหมดอินฟราเรด (IR)')),
                        selected: controller.controlMode == ControlModeV10.ir,
                        onSelected: controller.hasIr
                            ? (_) {
                                HapticFeedback.selectionClick();
                                controller.setControlMode(ControlModeV10.ir);
                              }
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => controller.sendKey(RemoteKeyCodeV4.channelDown),
                        child: const Text('CH -'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => controller.sendKey(RemoteKeyCodeV4.channelUp),
                        child: const Text('CH +'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => controller.sendKey(RemoteKeyCodeV4.tvInput),
                        child: const Text('แหล่งสัญญาณ'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: digits.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.0,
                  ),
                  itemBuilder: (context, index) {
                    final d = digits[index];
                    if (d == -1) {
                      return _NumBtnV10(
                        label: 'ย้อนกลับ',
                        color: tokens.controlFill,
                        onTap: () => controller.sendKey(RemoteKeyCodeV4.back, irFallback: IrAction.back),
                      );
                    }
                    if (d == -2) {
                      return _NumBtnV10(
                        label: 'ลบ',
                        color: tokens.controlFill,
                        onTap: controller.sendBackspace,
                      );
                    }
                    return _NumBtnV10(
                      label: '$d',
                      color: tokens.glassFill,
                      onTap: () => controller.sendKey(RemoteKeyCodeV4.digitKeyCode(d)!),
                    );
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('switch_hw_vol_v10'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ใช้ปุ่มข้างเครื่องคุมเสียงทีวี'),
                  subtitle: Text(
                    'กดปุ่มเพิ่ม-ลดเสียงข้างมือถือเพื่อปรับเสียงทีวีทันที',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: tokens.mutedText),
                  ),
                  value: controller.hardwareVolumeEnabled,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    controller.setHardwareVolumeEnabled(v);
                  },
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('btn_check_update_v10'),
                  onPressed: controller.isCheckingUpdate
                      ? null
                      : () async {
                          HapticFeedback.lightImpact();
                          await controller.checkForUpdates();
                          if (context.mounted && controller.availableUpdate != null) {
                            Navigator.of(context).pop();
                          }
                        },
                  icon: const Icon(Icons.system_update_rounded, size: 18),
                  label: Text(controller.isCheckingUpdate ? 'กำลังตรวจสอบอัปเดต...' : 'ตรวจสอบอัปเดต'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NumBtnV10 extends StatelessWidget {
  const _NumBtnV10({required this.label, required this.color, required this.onTap});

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

class AppShortcutPickerSheetV10 extends StatefulWidget {
  const AppShortcutPickerSheetV10({
    super.key,
    required this.slotIndex,
    required this.current,
    required this.onSelected,
  });

  final int slotIndex;
  final AppShortcutV2 current;
  final ValueChanged<AppShortcutV2> onSelected;

  @override
  State<AppShortcutPickerSheetV10> createState() => _AppShortcutPickerSheetV10State();
}

class _AppShortcutPickerSheetV10State extends State<AppShortcutPickerSheetV10> {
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
              'แก้ไขช่องแอปที่ ${widget.slotIndex + 1} (${widget.current.label})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'ชื่อแอปที่ต้องการ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _urlCtrl,
              decoration: const InputDecoration(
                labelText: 'ลิงก์เปิดแอป (เช่น https://...)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      final def = AppShortcutV2.defaultFour()[widget.slotIndex];
                      widget.onSelected(def);
                      Navigator.of(context).pop();
                    },
                    child: const Text('คืนค่าเดิม'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () {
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
                    child: const Text('บันทึกแอปเอง'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
