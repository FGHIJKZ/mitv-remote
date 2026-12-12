import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec_v4.dart';
import '../../services/update_checker_v19.dart';
import '../../state/remote_controller_v13.dart';
import '../../theme/app_theme_v2.dart';

class QuickToolsSheetV13 extends StatefulWidget {
  const QuickToolsSheetV13({super.key, required this.controller});

  final RemoteControllerV13 controller;

  @override
  State<QuickToolsSheetV13> createState() => _QuickToolsSheetV13State();
}

class _QuickToolsSheetV13State extends State<QuickToolsSheetV13> {
  final TextEditingController _hoursCtrl = TextEditingController();
  final TextEditingController _minutesCtrl = TextEditingController();

  RemoteControllerV13 get controller => widget.controller;

  @override
  void dispose() {
    _hoursCtrl.dispose();
    _minutesCtrl.dispose();
    super.dispose();
  }

  void _applyCustomSleepTimer() {
    final h = int.tryParse(_hoursCtrl.text.trim()) ?? 0;
    final m = int.tryParse(_minutesCtrl.text.trim()) ?? 0;
    final totalMinutes = h * 60 + m;
    if (totalMinutes <= 0) return;
    HapticFeedback.mediumImpact();
    controller.startSleepTimer(Duration(minutes: totalMinutes));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    const digits = [1, 2, 3, 4, 5, 6, 7, 8, 9, -1, 0, -2];

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            20 + MediaQuery.of(context).viewInsets.bottom,
          ),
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'v${UpdateCheckerV19.currentVersionName}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: tokens.mutedText),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('โหมด Wi-Fi'),
                          ),
                        ),
                        selected: controller.controlMode == ControlModeV13.wifi,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          controller.setControlMode(ControlModeV13.wifi);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('โหมดอินฟราเรด (IR)'),
                          ),
                        ),
                        selected: controller.controlMode == ControlModeV13.ir,
                        onSelected: controller.hasIr
                            ? (_) {
                                HapticFeedback.selectionClick();
                                controller.setControlMode(ControlModeV13.ir);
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
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                        onPressed: () => controller.sendKey(RemoteKeyCodeV4.channelDown),
                        child: const FittedBox(fit: BoxFit.scaleDown, child: Text('CH -')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                        onPressed: () => controller.sendKey(RemoteKeyCodeV4.channelUp),
                        child: const FittedBox(fit: BoxFit.scaleDown, child: Text('CH +')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                        onPressed: () => controller.sendKey(RemoteKeyCodeV4.tvInput),
                        child: const FittedBox(fit: BoxFit.scaleDown, child: Text('แหล่งสัญญาณ')),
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
                      return _NumBtnV12(
                        label: 'ย้อนกลับ',
                        color: tokens.controlFill,
                        onTap: () => controller.sendKey(RemoteKeyCodeV4.back, irFallback: IrAction.back),
                      );
                    }
                    if (d == -2) {
                      return _NumBtnV12(
                        label: 'ลบ',
                        color: tokens.controlFill,
                        onTap: controller.sendBackspace,
                      );
                    }
                    return _NumBtnV12(
                      label: '$d',
                      color: tokens.glassFill,
                      onTap: () => controller.sendKey(RemoteKeyCodeV4.digitKeyCode(d)!),
                    );
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('switch_hw_vol_v12'),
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
                const Divider(height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'ตั้งเวลาปิดทีวี (Sleep Timer)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (controller.sleepTimerRemaining != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        'เหลือ ${controller.sleepTimerFormatted}',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: tokens.cyanGlow,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final mins in const [15, 30, 60]) ...[
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            controller.startSleepTimer(Duration(minutes: mins));
                            Navigator.of(context).pop();
                          },
                          child: FittedBox(fit: BoxFit.scaleDown, child: Text('$mins นาที')),
                        ),
                      ),
                      if (mins != 60) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('input_sleep_hours_v12'),
                        controller: _hoursCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'ชั่วโมง',
                          hintText: '0',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: const Key('input_sleep_minutes_v12'),
                        controller: _minutesCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'นาที',
                          hintText: '45',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('btn_start_sleep_v12'),
                      onPressed: _applyCustomSleepTimer,
                      child: const Text('ตั้งเวลา'),
                    ),
                  ],
                ),
                if (controller.sleepTimerRemaining != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('btn_cancel_sleep_v12'),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      controller.cancelSleepTimer();
                    },
                    icon: Icon(Icons.timer_off_rounded, size: 18, color: tokens.powerRed),
                    label: Text('ยกเลิกการตั้งเวลาปิดทีวี', style: TextStyle(color: tokens.powerRed)),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('btn_paste_youtube_v12'),
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    final raw = data?.text ?? '';
                    await controller.handleSharedText(raw);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.smart_display_rounded, size: 18),
                  label: const Text('วางลิงก์ YouTube เปิดบนทีวี'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('btn_adb_authorize_v19'),
                  onPressed: controller.isAuthorizingAdb
                      ? null
                      : () async {
                          HapticFeedback.mediumImpact();
                          await controller.authorizeAdb();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                  icon: const Icon(Icons.developer_mode_rounded, size: 18),
                  label: Text(
                    controller.isAuthorizingAdb
                        ? 'กำลังรอการอนุญาตบนจอทีวี...'
                        : 'เชื่อมต่อ ADB เปิดแอปตรง (พอร์ต 5555)',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('btn_check_update_v12'),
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

class _NumBtnV12 extends StatelessWidget {
  const _NumBtnV12({required this.label, required this.color, required this.onTap});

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

class AppShortcutPickerSheetV13 extends StatefulWidget {
  const AppShortcutPickerSheetV13({
    super.key,
    required this.slotIndex,
    required this.current,
    required this.onSelected,
  });

  final int slotIndex;
  final AppShortcutV2 current;
  final ValueChanged<AppShortcutV2> onSelected;

  @override
  State<AppShortcutPickerSheetV13> createState() => _AppShortcutPickerSheetV13State();
}

class _AppShortcutPickerSheetV13State extends State<AppShortcutPickerSheetV13> {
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
