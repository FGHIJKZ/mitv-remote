import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/remote_codec_v4.dart';
import '../../services/update_checker_v21.dart';
import '../../state/remote_controller_v13.dart';
import '../../theme/app_theme_v2.dart';

class QuickToolsSheetV21 extends StatefulWidget {
  const QuickToolsSheetV21({super.key, required this.controller});

  final RemoteControllerV13 controller;

  @override
  State<QuickToolsSheetV21> createState() => _QuickToolsSheetV21State();
}

class _QuickToolsSheetV21State extends State<QuickToolsSheetV21> {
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
    _hoursCtrl.clear();
    _minutesCtrl.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF171430), Color(0xFF0E0C1F)],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.14), width: 1),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 18 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top grab handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),

                  // Clean Header (never overlaps status bar)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'เครื่องมือเพิ่มเติม',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                        ),
                        child: Text(
                          'v${UpdateCheckerV21.currentVersionName}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: tokens.mutedText,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).pop();
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                          child: const Icon(Icons.close_rounded, size: 18, color: Colors.white70),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Control Mode Segmented Glass Pill (Wi-Fi | IR)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1D1A33).withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _GlassSegmentV21(
                            label: 'โหมด Wi-Fi',
                            icon: Icons.wifi_rounded,
                            selected: controller.controlMode == ControlModeV13.wifi,
                            onTap: () => controller.setControlMode(ControlModeV13.wifi),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _GlassSegmentV21(
                            label: controller.hasIr ? 'อินฟราเรด (IR)' : 'ไม่มี IR',
                            icon: Icons.sensors_rounded,
                            selected: controller.controlMode == ControlModeV13.ir,
                            enabled: controller.hasIr,
                            onTap: () => controller.setControlMode(ControlModeV13.ir),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Live TV Storage & RAM Status Pill
                  if (controller.tvFreeStorageMb != null || controller.tvFreeRamMb != null)
                    Container(
                      key: const Key('tv_status_pill_v20'),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D1A33).withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tokens.cyanGlow.withValues(alpha: 0.25)),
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
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Card 1: TV Backlight (0-100%) + Night Mode + Audio Only
                  _GlassSectionCardV21(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.brightness_6_rounded, size: 18, color: tokens.cyanGlow),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ความสว่างหน้าจอทีวี',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                              ),
                            ),
                            Text(
                              '${controller.tvBacklight ?? 100}%',
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: tokens.cyanGlow,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _MiniGlassCircleV21(
                              key: const Key('btn_backlight_down_v20'),
                              icon: Icons.remove_rounded,
                              tooltip: 'ลดแสง 10%',
                              onTap: () => controller.setTvBacklight((controller.tvBacklight ?? 100) - 10),
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  activeTrackColor: tokens.cyanGlow,
                                  inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
                                  thumbColor: Colors.white,
                                  overlayColor: tokens.cyanGlow.withValues(alpha: 0.2),
                                  trackHeight: 5,
                                ),
                                child: Slider(
                                  key: const Key('slider_backlight_v20'),
                                  min: 0,
                                  max: 100,
                                  divisions: 20,
                                  value: (controller.tvBacklight ?? 100).toDouble().clamp(0, 100),
                                  onChanged: (v) => controller.setTvBacklight(v.round()),
                                ),
                              ),
                            ),
                            _MiniGlassCircleV21(
                              key: const Key('btn_backlight_up_v20'),
                              icon: Icons.add_rounded,
                              tooltip: 'เพิ่มแสง 10%',
                              onTap: () => controller.setTvBacklight((controller.tvBacklight ?? 100) + 10),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _GlassToggleButtonV21(
                                key: const Key('chip_night_mode_v20'),
                                icon: Icons.nights_stay_rounded,
                                label: 'โหมดกลางคืน',
                                active: controller.nightModeEnabled,
                                onTap: controller.toggleNightMode,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _GlassToggleButtonV21(
                                key: const Key('chip_audio_only_v20'),
                                icon: Icons.visibility_off_rounded,
                                label: 'ดับจอ ฟังเสียง',
                                active: controller.audioOnlyEnabled,
                                onTap: controller.toggleAudioOnly,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Card 2: Sound Tuning (4 DSP Presets + Auto-Tune Switch)
                  _GlassSectionCardV21(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.equalizer_rounded, size: 18, color: tokens.cyanGlow),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'จูนเสียงทีวี (DTS / Dolby)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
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
                                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                                  child: _GlassSegmentV21(
                                    key: Key('chip_sound_${item.$1.name}_v20'),
                                    label: item.$2,
                                    selected: controller.soundPreset == item.$1,
                                    compact: true,
                                    onTap: () => controller.applySoundPreset(item.$1),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Material(
                          type: MaterialType.transparency,
                          child: SwitchListTile(
                            key: const Key('switch_auto_sound_v20'),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            activeThumbColor: tokens.cyanGlow,
                            title: const Text(
                              'จูนเสียงอัตโนมัติตามแอปที่เปิด',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                            ),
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

                  const SizedBox(height: 12),

                  // Primary Gradient Action: Boost TV (Clear Cache + Free RAM)
                  GestureDetector(
                    key: const Key('btn_boost_tv_v20'),
                    onTap: controller.isBoostingTv
                        ? null
                        : () {
                            HapticFeedback.mediumImpact();
                            controller.boostTv();
                          },
                    child: AnimatedOpacity(
                      opacity: controller.isBoostingTv ? 0.65 : 1.0,
                      duration: const Duration(milliseconds: 140),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: tokens.accentGradient,
                          boxShadow: [
                            BoxShadow(
                              color: tokens.cyanGlow.withValues(alpha: 0.25),
                              blurRadius: 14,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.bolt_rounded, size: 20, color: Color(0xFF080A14)),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                controller.isBoostingTv
                                    ? 'กำลังล้างแคชและคืน RAM...'
                                    : 'เร่งความเร็วทีวี (ล้างแคช + คืน RAM)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF080A14),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Card 3: Sleep Timer
                  _GlassSectionCardV21(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.bedtime_rounded, size: 17, color: tokens.cyanGlow),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ตั้งเวลาปิดทีวี (Sleep Timer)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                              ),
                            ),
                            if (controller.sleepTimerRemaining != null)
                              Text(
                                controller.sleepTimerFormatted ?? '',
                                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                      color: tokens.cyanGlow,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (final mins in const [15, 30, 60]) ...[
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(right: mins == 60 ? 0 : 6),
                                  child: _GlassSegmentV21(
                                    key: Key('btn_sleep_${mins}_v12'),
                                    label: '$mins นาที',
                                    selected: false,
                                    compact: true,
                                    onTap: () => controller.startSleepTimer(Duration(minutes: mins)),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: const Key('input_sleep_hours_v12'),
                                controller: _hoursCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                decoration: InputDecoration(
                                  labelText: 'ชั่วโมง',
                                  hintText: '0',
                                  isDense: true,
                                  filled: true,
                                  fillColor: Colors.white.withValues(alpha: 0.05),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                                decoration: InputDecoration(
                                  labelText: 'นาที',
                                  hintText: '45',
                                  isDense: true,
                                  filled: true,
                                  fillColor: Colors.white.withValues(alpha: 0.05),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              key: const Key('btn_start_sleep_v12'),
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.cyanGlow,
                                foregroundColor: const Color(0xFF080A14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                              ),
                              onPressed: _applyCustomSleepTimer,
                              child: const Text('ตั้งเวลา', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                        if (controller.sleepTimerRemaining != null) ...[
                          const SizedBox(height: 8),
                          _GlassActionTileV21(
                            key: const Key('btn_cancel_sleep_v12'),
                            icon: Icons.timer_off_rounded,
                            iconColor: tokens.powerRed,
                            label: 'ยกเลิกการตั้งเวลาปิดทีวี',
                            labelColor: tokens.powerRed,
                            onTap: controller.cancelSleepTimer,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Card 4: Preferences & Quick Actions
                  _GlassSectionCardV21(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Column(
                      children: [
                        Material(
                          type: MaterialType.transparency,
                          child: SwitchListTile(
                            key: const Key('switch_hw_vol_v12'),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            activeThumbColor: tokens.cyanGlow,
                            title: const Text(
                              'ใช้ปุ่มข้างเครื่องคุมเสียงทีวี',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                            value: controller.hardwareVolumeEnabled,
                            onChanged: (v) {
                              HapticFeedback.selectionClick();
                              controller.setHardwareVolumeEnabled(v);
                            },
                          ),
                        ),
                        Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                        _GlassActionTileV21(
                          key: const Key('btn_tv_input_v21'),
                          icon: Icons.input_rounded,
                          label: 'เปลี่ยนแหล่งสัญญาณ (HDMI / Input)',
                          onTap: () {
                            controller.sendKey(RemoteKeyCodeV4.tvInput);
                            Navigator.of(context).pop();
                          },
                        ),
                        Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                        _GlassActionTileV21(
                          key: const Key('btn_paste_youtube_v12'),
                          icon: Icons.smart_display_rounded,
                          label: 'วางลิงก์ YouTube เปิดบนทีวี',
                          onTap: () async {
                            final data = await Clipboard.getData(Clipboard.kTextPlain);
                            final raw = data?.text ?? '';
                            await controller.handleSharedText(raw);
                            if (context.mounted) Navigator.of(context).pop();
                          },
                        ),
                        Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                        _GlassActionTileV21(
                          key: const Key('btn_adb_authorize_v19'),
                          icon: Icons.developer_mode_rounded,
                          label: controller.isAuthorizingAdb
                              ? 'กำลังรอการอนุญาตบนจอทีวี...'
                              : 'เชื่อมต่อ ADB เปิดแอปตรง (พอร์ต 5555)',
                          onTap: controller.isAuthorizingAdb
                              ? null
                              : () async {
                                  await controller.authorizeAdb();
                                  if (context.mounted) Navigator.of(context).pop();
                                },
                        ),
                        Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                        _GlassActionTileV21(
                          key: const Key('btn_check_update_v12'),
                          icon: Icons.system_update_rounded,
                          label: controller.isCheckingUpdate ? 'กำลังตรวจสอบอัปเดต...' : 'ตรวจสอบอัปเดต',
                          onTap: controller.isCheckingUpdate
                              ? null
                              : () async {
                                  await controller.checkForUpdates();
                                  if (context.mounted && controller.availableUpdate != null) {
                                    Navigator.of(context).pop();
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GlassSectionCardV21 extends StatelessWidget {
  const _GlassSectionCardV21({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFF1D1A33).withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: child,
    );
  }
}

class _GlassSegmentV21 extends StatelessWidget {
  const _GlassSegmentV21({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.enabled = true,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final bool enabled;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    return GestureDetector(
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              onTap();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 10,
          vertical: compact ? 8 : 10,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: selected ? tokens.accentGradient : null,
          color: selected ? null : Colors.white.withValues(alpha: enabled ? 0.06 : 0.03),
          border: selected
              ? null
              : Border.all(color: Colors.white.withValues(alpha: enabled ? 0.11 : 0.05)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: selected
                    ? const Color(0xFF080A14)
                    : (enabled ? Colors.white70 : Colors.white30),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: compact ? 12.5 : 13.5,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? const Color(0xFF080A14)
                        : (enabled ? Colors.white.withValues(alpha: 0.88) : Colors.white38),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassToggleButtonV21 extends StatelessWidget {
  const _GlassToggleButtonV21({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: active
              ? tokens.cyanGlow.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.05),
          border: Border.all(
            color: active ? tokens.cyanGlow : Colors.white.withValues(alpha: 0.12),
            width: active ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: active ? tokens.cyanGlow : Colors.white70),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: active ? tokens.cyanGlow : Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniGlassCircleV21 extends StatelessWidget {
  const _MiniGlassCircleV21({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.08),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}

class _GlassActionTileV21 extends StatelessWidget {
  const _GlassActionTileV21({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.labelColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    return InkWell(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              onTap!();
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 19, color: iconColor ?? tokens.cyanGlow),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: labelColor ?? Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: Colors.white.withValues(alpha: 0.35)),
          ],
        ),
      ),
    );
  }
}
