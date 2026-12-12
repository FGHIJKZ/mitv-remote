import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec_v4.dart';
import '../../services/update_checker_v20.dart';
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
  void initState() {
    super.initState();
    controller.refreshTvStatus();
  }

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
                      'v${UpdateCheckerV20.currentVersionName}',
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
                // TV Live Storage & RAM Status + Speed Boost
                if (controller.tvFreeStorageMb != null || controller.tvFreeRamMb != null)
                  Container(
                    key: const Key('tv_status_pill_v20'),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: tokens.glassFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: tokens.glassBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.memory_rounded, size: 16, color: tokens.cyanGlow),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            [
                              if (controller.tvFreeStorageMb != null)
                                'พื้นที่ว่าง ${(controller.tvFreeStorageMb! / 1024).toStringAsFixed(1)} GB',
                              if (controller.tvFreeRamMb != null)
                                'RAM ว่าง ${controller.tvFreeRamMb} MB',
                            ].join('  •  '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),

                // TV Backlight Slider (0-100%) + Night Mode + Audio Only
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: tokens.glassFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: tokens.glassBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.brightness_6_rounded, size: 17, color: tokens.cyanGlow),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'ความสว่างหน้าจอทีวี',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${controller.tvBacklight ?? 100}%',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: tokens.cyanGlow,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            key: const Key('btn_backlight_down_v20'),
                            tooltip: 'ลดแสง 10%',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              controller.setTvBacklight((controller.tvBacklight ?? 100) - 10);
                            },
                            icon: const Icon(Icons.remove_circle_outline_rounded, size: 22),
                          ),
                          Expanded(
                            child: Slider(
                              key: const Key('slider_backlight_v20'),
                              min: 0,
                              max: 100,
                              divisions: 20,
                              value: (controller.tvBacklight ?? 100).toDouble().clamp(0, 100),
                              onChanged: (v) => controller.setTvBacklight(v.round()),
                            ),
                          ),
                          IconButton(
                            key: const Key('btn_backlight_up_v20'),
                            tooltip: 'เพิ่มแสง 10%',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              controller.setTvBacklight((controller.tvBacklight ?? 100) + 10);
                            },
                            icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: FilterChip(
                              key: const Key('chip_night_mode_v20'),
                              selected: controller.nightModeEnabled,
                              avatar: const Icon(Icons.nights_stay_rounded, size: 16),
                              label: const FittedBox(fit: BoxFit.scaleDown, child: Text('โหมดกลางคืน')),
                              onSelected: (_) {
                                HapticFeedback.mediumImpact();
                                controller.toggleNightMode();
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilterChip(
                              key: const Key('chip_audio_only_v20'),
                              selected: controller.audioOnlyEnabled,
                              avatar: const Icon(Icons.visibility_off_rounded, size: 16),
                              label: const FittedBox(fit: BoxFit.scaleDown, child: Text('ดับจอ ฟังเสียง')),
                              onSelected: (_) {
                                HapticFeedback.mediumImpact();
                                controller.toggleAudioOnly();
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Sound Tuning (4 hardware DSP presets + Auto-Tune switch)
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  decoration: BoxDecoration(
                    color: tokens.glassFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: tokens.glassBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.equalizer_rounded, size: 17, color: tokens.cyanGlow),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'จูนเสียงทีวี (DTS / Dolby)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final item in const [
                            (SoundPresetV20.standard, 'มาตรฐาน'),
                            (SoundPresetV20.cinema, 'ดูหนัง'),
                            (SoundPresetV20.voice, 'พูดชัด'),
                            (SoundPresetV20.music, 'เพลง'),
                          ]) ...[
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: ChoiceChip(
                                  key: Key('chip_sound_${item.$1.name}_v20'),
                                  padding: EdgeInsets.zero,
                                  labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                                  label: FittedBox(fit: BoxFit.scaleDown, child: Text(item.$2)),
                                  selected: controller.soundPreset == item.$1,
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    controller.applySoundPreset(item.$1);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Material(
                        type: MaterialType.transparency,
                        child: SwitchListTile(
                          key: const Key('switch_auto_sound_v20'),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('จูนเสียงอัตโนมัติตามแอปที่เปิด'),
                          value: controller.autoSoundTuneEnabled,
                          onChanged: (v) {
                            HapticFeedback.selectionClick();
                            controller.setAutoSoundTuneEnabled(v);
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  key: const Key('btn_boost_tv_v20'),
                  onPressed: controller.isBoostingTv
                      ? null
                      : () async {
                          HapticFeedback.mediumImpact();
                          await controller.boostTv();
                        },
                  icon: const Icon(Icons.cleaning_services_rounded, size: 18),
                  label: Text(
                    controller.isBoostingTv
                        ? 'กำลังล้างแคชและคืน RAM...'
                        : 'เร่งความเร็วทีวี (ล้างแคช + คืน RAM)',
                  ),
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
