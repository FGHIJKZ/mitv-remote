import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../services/update_checker_v23.dart';
import '../../state/remote_controller_v13.dart';
import '../../theme/app_theme_v2.dart';

class QuickToolsSheetV23 extends StatefulWidget {
  const QuickToolsSheetV23({super.key, required this.controller});

  final RemoteControllerV13 controller;

  @override
  State<QuickToolsSheetV23> createState() => _QuickToolsSheetV23State();
}

class _QuickToolsSheetV23State extends State<QuickToolsSheetV23> {
  static const Color _iosIndigo = Color(0xFF5E5CE6);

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

  void _openManageCardsSheet() {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ManageAppCardsSheetV23(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final backlight = (controller.tvBacklight ?? 100).clamp(0, 100);

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tokens.sheetTop.withValues(alpha: 0.90),
                    tokens.sheetBottom.withValues(alpha: 0.95),
                  ],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withValues(alpha: 0.24),
                    width: 0.9,
                  ),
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
                      // iOS Sheet Grabber
                      Center(
                        child: Container(
                          width: 38,
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.30),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),

                      // Header
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'เครื่องมือเพิ่มเติม',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                                width: 0.7,
                              ),
                            ),
                            child: const Text(
                              'v${UpdateCheckerV23.currentVersionName}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFEBEBF5),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Semantics(
                            button: true,
                            label: 'ปิดหน้าต่างเครื่องมือ',
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                Navigator.of(context).pop();
                              },
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.14),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    width: 0.7,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Live TV Storage & RAM Pill
                      if (controller.tvFreeStorageMb != null || controller.tvFreeRamMb != null)
                        Container(
                          key: const Key('tv_status_pill_v20'),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15),
                              width: 0.7,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.memory_rounded,
                                size: 16,
                                color: tokens.cyanGlow,
                              ),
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
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Card 1: iOS Control Center Brightness + Night Mode + True Screen Off
                      _IosLiquidCardV23(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.wb_sunny_rounded,
                                  size: 18,
                                  color: Color(0xFFFFD60A),
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'ความสว่างหน้าจอทีวี',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$backlight%',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFEBEBF5),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _IosCircleStepButtonV23(
                                  key: const Key('btn_backlight_down_v20'),
                                  icon: Icons.remove_rounded,
                                  tooltip: 'ลดแสง 10%',
                                  onTap: () => controller.setTvBacklight(backlight - 10),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _IosBrightnessCapsuleSliderV23(
                                    key: const Key('slider_backlight_v20'),
                                    value: backlight,
                                    onChanged: (v) => controller.setTvBacklight(v),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _IosCircleStepButtonV23(
                                  key: const Key('btn_backlight_up_v20'),
                                  icon: Icons.add_rounded,
                                  tooltip: 'เพิ่มแสง 10%',
                                  onTap: () => controller.setTvBacklight(backlight + 10),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _IosControlTileV23(
                                    key: const Key('chip_night_mode_v20'),
                                    icon: Icons.nights_stay_rounded,
                                    label: 'โหมดกลางคืน',
                                    active: controller.nightModeEnabled,
                                    activeColor: _iosIndigo,
                                    onTap: controller.toggleNightMode,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _IosControlTileV23(
                                    key: const Key('chip_audio_only_v20'),
                                    icon: controller.audioOnlyEnabled
                                        ? Icons.visibility_rounded
                                        : Icons.visibility_off_rounded,
                                    label: controller.audioOnlyEnabled
                                        ? 'เปิดหน้าจอคืน'
                                        : 'ดับจอ ฟังเสียง',
                                    active: controller.audioOnlyEnabled,
                                    activeColor: tokens.cyanGlow,
                                    onTap: controller.toggleAudioOnly,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Card 2: Sound Tuning (iOS Segmented Control + iOS Switch)
                      _IosLiquidCardV23(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 18,
                                  color: tokens.cyanGlow,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'จูนเสียงทีวี (DTS / Dolby)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.34),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  width: 0.7,
                                ),
                              ),
                              child: Row(
                                children: [
                                  for (final item in const [
                                    (SoundPresetV20.standard, 'มาตรฐาน'),
                                    (SoundPresetV20.cinema, 'ดูหนัง'),
                                    (SoundPresetV20.voice, 'พูดชัด'),
                                    (SoundPresetV20.music, 'เพลง'),
                                  ])
                                    Expanded(
                                      child: _IosSegmentItemV23(
                                        key: Key('chip_sound_${item.$1.name}_v20'),
                                        label: item.$2,
                                        selected: controller.soundPreset == item.$1,
                                        onTap: () => controller.applySoundPreset(item.$1),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Divider(height: 1, color: Colors.white.withValues(alpha: 0.10)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'จูนเสียงอัตโนมัติตามแอปที่เปิด',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                _IosToggleSwitchV23(
                                  key: const Key('switch_auto_sound_v20'),
                                  activeColor: tokens.onlineGreen,
                                  value: controller.autoSoundTuneEnabled,
                                  onChanged: (v) {
                                    HapticFeedback.selectionClick();
                                    controller.setAutoSoundTuneEnabled(v);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Primary iOS Liquid Action: Speed Boost
                      GestureDetector(
                        key: const Key('btn_boost_tv_v20'),
                        onTap: controller.isBoostingTv
                            ? null
                            : () {
                                HapticFeedback.mediumImpact();
                                controller.boostTv();
                              },
                        child: AnimatedOpacity(
                          opacity: controller.isBoostingTv ? 0.6 : 1.0,
                          duration: const Duration(milliseconds: 140),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: tokens.accentGradient,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                                width: 0.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: tokens.cyanGlow.withValues(alpha: 0.28),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.bolt_rounded,
                                  size: 20,
                                  color: Color(0xFF080A14),
                                ),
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
                                      fontSize: 14.5,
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
                      _IosLiquidCardV23(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.bedtime_rounded,
                                  size: 18,
                                  color: tokens.purpleGlow,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'ตั้งเวลาปิดทีวี',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                if (controller.sleepTimerRemaining != null)
                                  Text(
                                    controller.sleepTimerFormatted ?? '',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.cyanGlow,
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
                                      padding: EdgeInsets.only(right: mins == 60 ? 0 : 8),
                                      child: _IosGlassPillButtonV23(
                                        key: Key('btn_sleep_${mins}_v12'),
                                        label: '$mins นาที',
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
                                    style: const TextStyle(color: Colors.white, fontSize: 14),
                                    decoration: InputDecoration(
                                      labelText: 'ชั่วโมง',
                                      hintText: '0',
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white.withValues(alpha: 0.07),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide(
                                          color: Colors.white.withValues(alpha: 0.14),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide(
                                          color: Colors.white.withValues(alpha: 0.14),
                                        ),
                                      ),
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
                                    style: const TextStyle(color: Colors.white, fontSize: 14),
                                    decoration: InputDecoration(
                                      labelText: 'นาที',
                                      hintText: '45',
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white.withValues(alpha: 0.07),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide(
                                          color: Colors.white.withValues(alpha: 0.14),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide(
                                          color: Colors.white.withValues(alpha: 0.14),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(
                                  key: const Key('btn_start_sleep_v12'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: tokens.cyanGlow,
                                    foregroundColor: const Color(0xFF080A14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                                  ),
                                  onPressed: _applyCustomSleepTimer,
                                  child: const Text(
                                    'ตั้งเวลา',
                                    style: TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ],
                            ),
                            if (controller.sleepTimerRemaining != null) ...[
                              const SizedBox(height: 10),
                              _IosFooterRowV23(
                                key: const Key('btn_cancel_sleep_v12'),
                                icon: Icons.timer_off_rounded,
                                iconColor: tokens.powerRed,
                                label: 'ยกเลิกการตั้งเวลาปิดทีวี',
                                labelColor: tokens.powerRed,
                                showChevron: false,
                                onTap: controller.cancelSleepTimer,
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Card 4: 4-Theme Selector (iOS Liquid Glass Swatches)
                      _IosLiquidCardV23(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.palette_rounded,
                                  size: 18,
                                  color: tokens.cyanGlow,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'ธีมแอป (iOS Liquid Glass)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                for (final preset in AppThemePresetV23.values) ...[
                                  Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: preset == AppThemePresetV23.values.last ? 0 : 6,
                                      ),
                                      child: GestureDetector(
                                        key: Key('btn_theme_${preset.name}_v23'),
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          controller.setThemePreset(preset);
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 160),
                                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(14),
                                            color: controller.themePreset == preset
                                                ? preset.accentSwatch.withValues(alpha: 0.22)
                                                : Colors.white.withValues(alpha: 0.07),
                                            border: Border.all(
                                              color: controller.themePreset == preset
                                                  ? preset.accentSwatch
                                                  : Colors.white.withValues(alpha: 0.14),
                                              width: controller.themePreset == preset ? 1.4 : 0.7,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 18,
                                                height: 18,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: preset.bgSwatch,
                                                  border: Border.all(
                                                    color: preset.accentSwatch,
                                                    width: 2.5,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(
                                                  preset.label,
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: controller.themePreset == preset
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Card 5: TV App Management, APK Installer & Update Check
                      _IosLiquidCardV23(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: Column(
                          children: [
                            _IosFooterRowV23(
                              key: const Key('btn_install_apk_v23'),
                              icon: Icons.install_mobile_rounded,
                              iconColor: tokens.onlineGreen,
                              label: controller.isInstallingApk
                                  ? 'กำลังส่งและติดตั้ง APK ลงทีวี...'
                                  : 'ติดตั้งไฟล์ APK ลงทีวี',
                              onTap: controller.isInstallingApk
                                  ? null
                                  : () async {
                                      await controller.pickAndInstallApkToTv();
                                    },
                            ),
                            Divider(height: 1, color: Colors.white.withValues(alpha: 0.10)),
                            _IosFooterRowV23(
                              key: const Key('btn_manage_cards_v23'),
                              icon: Icons.apps_rounded,
                              iconColor: tokens.purpleGlow,
                              label: 'จัดการการ์ดแอป (ดึงจากทีวี)',
                              onTap: _openManageCardsSheet,
                            ),
                            Divider(height: 1, color: Colors.white.withValues(alpha: 0.10)),
                            _IosFooterRowV23(
                              key: const Key('btn_check_update_v12'),
                              icon: Icons.system_update_rounded,
                              iconColor: tokens.cyanGlow,
                              label: controller.isCheckingUpdate
                                  ? 'กำลังตรวจสอบอัปเดต...'
                                  : 'ตรวจสอบอัปเดต',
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
            ),
          ),
        );
      },
    );
  }
}

class _ManageAppCardsSheetV23 extends StatefulWidget {
  const _ManageAppCardsSheetV23({required this.controller});

  final RemoteControllerV13 controller;

  @override
  State<_ManageAppCardsSheetV23> createState() => _ManageAppCardsSheetV23State();
}

class _ManageAppCardsSheetV23State extends State<_ManageAppCardsSheetV23> {
  int _selectedSlot = 0;
  String? _pickedImagePath;
  final TextEditingController _labelCtrl = TextEditingController();
  bool _saving = false;

  RemoteControllerV13 get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    controller.loadTvInstalledApps();
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _assignPackage(String pkg) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await controller.assignTvAppToSlot(
        slotIndex: _selectedSlot,
        packageName: pkg,
        customLabel: _labelCtrl.text.trim().isEmpty ? null : _labelCtrl.text.trim(),
        customIconPath: _pickedImagePath,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final pkgs = controller.tvInstalledPackages;

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.82,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tokens.sheetTop.withValues(alpha: 0.92),
                    tokens.sheetBottom.withValues(alpha: 0.96),
                  ],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.24), width: 0.9),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + bottomInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.30),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'จัดการการ์ดแอป (ดึงจากทีวี)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded, color: Colors.white70),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '1) เลือกช่องการ์ดที่ต้องการเปลี่ยน (ช่อง ${_selectedSlot + 1}):',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tokens.mutedText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: controller.shortcuts.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, idx) {
                            final app = controller.shortcuts[idx];
                            final selected = idx == _selectedSlot;
                            return GestureDetector(
                              key: Key('btn_pick_slot_${idx}_v23'),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedSlot = idx);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: selected
                                      ? tokens.cyanGlow.withValues(alpha: 0.24)
                                      : Colors.white.withValues(alpha: 0.08),
                                  border: Border.all(
                                    color: selected
                                        ? tokens.cyanGlow
                                        : Colors.white.withValues(alpha: 0.14),
                                  ),
                                ),
                                child: Text(
                                  '${idx + 1}. ${app.label}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _labelCtrl,
                              style: const TextStyle(color: Colors.white, fontSize: 13.5),
                              decoration: InputDecoration(
                                hintText: 'ตั้งชื่อการ์ดเอง (ไม่บังคับ)',
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.07),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            key: const Key('btn_pick_custom_logo_v23'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () async {
                              final path = await controller.pickCustomCardImage();
                              if (path != null && mounted) {
                                setState(() => _pickedImagePath = path);
                              }
                            },
                            icon: Icon(
                              _pickedImagePath != null ? Icons.check_circle_rounded : Icons.image_rounded,
                              size: 17,
                              color: _pickedImagePath != null ? tokens.onlineGreen : tokens.cyanGlow,
                            ),
                            label: Text(_pickedImagePath != null ? 'เลือกรูปแล้ว' : 'เลือกรูป'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '2) แตะเลือกแอปที่ติดตั้งอยู่บนทีวี (ดึงโลโก้ให้อัตโนมัติ):',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tokens.mutedText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: controller.isLoadingTvApps || _saving
                            ? const Center(child: CircularProgressIndicator())
                            : pkgs.isEmpty
                                ? Center(
                                    child: Text(
                                      'ไม่พบรายชื่อแอปจากทีวี\nกรุณาตรวจสอบว่าทีวีเปิดอยู่และเชื่อม ADB พอร์ต 5555 แล้ว',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: tokens.mutedText, fontSize: 13),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: pkgs.length,
                                    separatorBuilder: (_, _) =>
                                        Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                                    itemBuilder: (_, idx) {
                                      final pkg = pkgs[idx];
                                      final title = AppShortcutV2.friendlyAppName(pkg);
                                      return ListTile(
                                        key: Key('tv_app_item_$pkg'),
                                        dense: true,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                                        leading: Icon(Icons.tv_rounded, color: tokens.cyanGlow, size: 20),
                                        title: Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        subtitle: Text(
                                          pkg,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: tokens.mutedText, fontSize: 11.5),
                                        ),
                                        trailing: Icon(
                                          Icons.add_circle_outline_rounded,
                                          color: tokens.cyanGlow,
                                          size: 20,
                                        ),
                                        onTap: () => _assignPackage(pkg),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _IosLiquidCardV23 extends StatelessWidget {
  const _IosLiquidCardV23({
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
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 0.8,
        ),
      ),
      child: child,
    );
  }
}

class _IosBrightnessCapsuleSliderV23 extends StatelessWidget {
  const _IosBrightnessCapsuleSliderV23({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final int value;
  final ValueChanged<int> onChanged;

  void _updateFromLocalX(double localX, double width) {
    if (width <= 0) return;
    final pct = ((localX / width).clamp(0.0, 1.0) * 100).round();
    final stepped = ((pct / 5).round() * 5).clamp(0, 100);
    if (stepped != value) {
      HapticFeedback.selectionClick();
      onChanged(stepped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fraction = (value / 100).clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _updateFromLocalX(d.localPosition.dx, width),
          onHorizontalDragUpdate: (d) => _updateFromLocalX(d.localPosition.dx, width),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.34),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 0.7,
                ),
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 90),
                    curve: Curves.easeOut,
                    widthFactor: fraction,
                    heightFactor: 1.0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.90),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 14),
                    child: Icon(
                      Icons.wb_sunny_rounded,
                      size: 19,
                      color: fraction > 0.14
                          ? const Color(0xFF1C1C1E)
                          : Colors.white.withValues(alpha: 0.75),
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

class _IosCircleStepButtonV23 extends StatelessWidget {
  const _IosCircleStepButtonV23({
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
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
              width: 0.7,
            ),
          ),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}

class _IosControlTileV23 extends StatelessWidget {
  const _IosControlTileV23({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: active ? activeColor : Colors.white.withValues(alpha: 0.10),
          border: Border.all(
            color: active
                ? Colors.white.withValues(alpha: 0.30)
                : Colors.white.withValues(alpha: 0.14),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: Colors.white),
            const SizedBox(width: 7),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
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

class _IosSegmentItemV23 extends StatelessWidget {
  const _IosSegmentItemV23({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 38),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          color: selected ? Colors.white.withValues(alpha: 0.22) : Colors.transparent,
          border: selected
              ? Border.all(color: Colors.white.withValues(alpha: 0.24), width: 0.7)
              : null,
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : const Color(0xFFEBEBF5).withValues(alpha: 0.72),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IosGlassPillButtonV23 extends StatelessWidget {
  const _IosGlassPillButtonV23({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.white.withValues(alpha: 0.10),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.16),
            width: 0.7,
          ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IosFooterRowV23 extends StatelessWidget {
  const _IosFooterRowV23({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor = Colors.white,
    this.labelColor = Colors.white,
    this.showChevron = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color iconColor;
  final Color labelColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              onTap!();
            },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                  ),
                ),
              ),
              if (showChevron)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Colors.white.withValues(alpha: 0.42),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IosToggleSwitchV23 extends StatelessWidget {
  const _IosToggleSwitchV23({
    super.key,
    required this.value,
    required this.activeColor,
    required this.onChanged,
  });

  final bool value;
  final Color activeColor;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: 50,
          height: 30,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: value ? activeColor : Colors.white.withValues(alpha: 0.22),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 4,
                    offset: const Offset(0, 1.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
