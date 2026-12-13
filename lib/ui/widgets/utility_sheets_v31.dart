import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec_v4.dart';
import '../../services/update_checker_v31.dart';
import '../../state/remote_controller_v13.dart';
import '../../theme/app_theme_v2.dart';

class _SheetStyleV31 {
  const _SheetStyleV31({
    required this.sheetRadius,
    required this.cardRadius,
    required this.buttonRadius,
    required this.useCapsuleSlider,
    required this.useSegmentedTrack,
    required this.useRoundedRectStepBtn,
    required this.cardFill,
    required this.cardBorder,
    required this.sheetTop,
    required this.sheetBottom,
    required this.sheetTopBorder,
  });

  final double sheetRadius;
  final double cardRadius;
  final double buttonRadius;
  final bool useCapsuleSlider;
  final bool useSegmentedTrack;
  final bool useRoundedRectStepBtn;
  final Color cardFill;
  final Color cardBorder;
  final Color sheetTop;
  final Color sheetBottom;
  final Color sheetTopBorder;

  static _SheetStyleV31 of(AppThemePresetV23 preset, RemoteThemeColorsV2 tokens) {
    return switch (preset) {
      AppThemePresetV23.midnight => _SheetStyleV31(
          sheetRadius: 28,
          cardRadius: 20,
          buttonRadius: 14,
          useCapsuleSlider: false,
          useSegmentedTrack: false,
          useRoundedRectStepBtn: false,
          cardFill: const Color(0xFF1D1A33).withValues(alpha: 0.72),
          cardBorder: Colors.white.withValues(alpha: 0.14),
          sheetTop: const Color(0xFF1A1734).withValues(alpha: 0.95),
          sheetBottom: const Color(0xFF0E0C1E).withValues(alpha: 0.98),
          sheetTopBorder: Colors.white.withValues(alpha: 0.18),
        ),
      AppThemePresetV23.graphite => _SheetStyleV31(
          sheetRadius: 32,
          cardRadius: 24,
          buttonRadius: 18,
          useCapsuleSlider: true,
          useSegmentedTrack: true,
          useRoundedRectStepBtn: false,
          cardFill: Colors.white.withValues(alpha: 0.08),
          cardBorder: Colors.white.withValues(alpha: 0.18),
          sheetTop: tokens.sheetTop.withValues(alpha: 0.92),
          sheetBottom: tokens.sheetBottom.withValues(alpha: 0.96),
          sheetTopBorder: Colors.white.withValues(alpha: 0.26),
        ),
      AppThemePresetV23.amoled => _SheetStyleV31(
          sheetRadius: 18,
          cardRadius: 12,
          buttonRadius: 12,
          useCapsuleSlider: false,
          useSegmentedTrack: false,
          useRoundedRectStepBtn: true,
          cardFill: const Color(0xFF000000),
          cardBorder: tokens.cyanGlow.withValues(alpha: 0.48),
          sheetTop: const Color(0xFF000000),
          sheetBottom: const Color(0xFF000000),
          sheetTopBorder: tokens.cyanGlow.withValues(alpha: 0.65),
        ),
      AppThemePresetV23.cinema => _SheetStyleV31(
          sheetRadius: 22,
          cardRadius: 18,
          buttonRadius: 14,
          useCapsuleSlider: true,
          useSegmentedTrack: true,
          useRoundedRectStepBtn: true,
          cardFill: const Color(0xFF191510),
          cardBorder: tokens.cyanGlow.withValues(alpha: 0.62),
          sheetTop: const Color(0xFF16130E),
          sheetBottom: const Color(0xFF0B0907),
          sheetTopBorder: tokens.cyanGlow.withValues(alpha: 0.78),
        ),
    };
  }
}

class QuickToolsSheetV31 extends StatefulWidget {
  const QuickToolsSheetV31({super.key, required this.controller});

  final RemoteControllerV13 controller;

  @override
  State<QuickToolsSheetV31> createState() => _QuickToolsSheetV31State();
}

class _QuickToolsSheetV31State extends State<QuickToolsSheetV31> {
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

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
        final preset = controller.themePreset;
        final style = _SheetStyleV31.of(preset, tokens);
        final fg = tokens.primaryText;
        final subtleBg = preset == AppThemePresetV23.amoled
            ? const Color(0xFF0A0F0D)
            : (preset == AppThemePresetV23.cinema
                ? const Color(0xFF231E17)
                : Colors.white.withValues(alpha: 0.09));
        final dividerColor = preset == AppThemePresetV23.amoled
            ? tokens.cyanGlow.withValues(alpha: 0.22)
            : (preset == AppThemePresetV23.cinema
                ? tokens.cyanGlow.withValues(alpha: 0.24)
                : Colors.white.withValues(alpha: 0.10));
        final backlight = (controller.tvBacklight ?? 100).clamp(0, 100);

        final sheetContent = Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [style.sheetTop, style.sheetBottom],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(style.sheetRadius)),
            border: Border(
              top: BorderSide(color: style.sheetTopBorder, width: 1.0),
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
                  // Sheet Grabber
                  Center(
                    child: Container(
                      width: 38,
                      height: 4.5,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: preset == AppThemePresetV23.amoled ||
                                preset == AppThemePresetV23.cinema
                            ? tokens.cyanGlow.withValues(alpha: 0.55)
                            : fg.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),

                  // Header
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'เครื่องมือเพิ่มเติม',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: fg,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: subtleBg,
                          borderRadius: BorderRadius.circular(style.buttonRadius),
                          border: Border.all(color: style.cardBorder, width: 0.8),
                        ),
                        child: Text(
                          'v${UpdateCheckerV31.currentVersionName}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tokens.mutedText,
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
                              shape: style.useRoundedRectStepBtn
                                  ? BoxShape.rectangle
                                  : BoxShape.circle,
                              borderRadius: style.useRoundedRectStepBtn
                                  ? BorderRadius.circular(10)
                                  : null,
                              color: subtleBg,
                              border: Border.all(color: style.cardBorder, width: 0.8),
                            ),
                            child: Icon(Icons.close_rounded, size: 16, color: fg),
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
                        color: style.cardFill,
                        borderRadius: BorderRadius.circular(style.cardRadius),
                        border: Border.all(color: style.cardBorder, width: 0.9),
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
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: fg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Card 1: Theme-Adaptive TV Brightness + Night Mode + True Screen Off
                  _ThemedCardV31(
                    style: style,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.wb_sunny_rounded,
                              size: 18,
                              color: preset == AppThemePresetV23.amoled
                                  ? tokens.cyanGlow
                                  : const Color(0xFFFFD60A),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ความสว่างหน้าจอทีวี',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: fg,
                                ),
                              ),
                            ),
                            Text(
                              '$backlight%',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: tokens.cyanGlow,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _StepButtonV31(
                              key: const Key('btn_backlight_down_v20'),
                              icon: Icons.remove_rounded,
                              tooltip: 'ลดแสง 10%',
                              style: style,
                              subtleBg: subtleBg,
                              onTap: () => controller.setTvBacklight(backlight - 10),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: style.useCapsuleSlider
                                  ? _CapsuleBrightnessSliderV31(
                                      key: const Key('slider_backlight_v20'),
                                      value: backlight,
                                      preset: preset,
                                      tokens: tokens,
                                      onChanged: (v) => controller.setTvBacklight(v),
                                    )
                                  : _SlimBrightnessSliderV31(
                                      key: const Key('slider_backlight_v20'),
                                      value: backlight,
                                      preset: preset,
                                      tokens: tokens,
                                      onChanged: (v) => controller.setTvBacklight(v),
                                    ),
                            ),
                            const SizedBox(width: 10),
                            _StepButtonV31(
                              key: const Key('btn_backlight_up_v20'),
                              icon: Icons.add_rounded,
                              tooltip: 'เพิ่มแสง 10%',
                              style: style,
                              subtleBg: subtleBg,
                              onTap: () => controller.setTvBacklight(backlight + 10),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _ToggleTileV31(
                                key: const Key('chip_night_mode_v20'),
                                icon: Icons.nights_stay_rounded,
                                label: 'โหมดกลางคืน',
                                active: controller.nightModeEnabled,
                                activeColor: preset == AppThemePresetV23.cinema ||
                                        preset == AppThemePresetV23.amoled
                                    ? tokens.cyanGlow
                                    : _iosIndigo,
                                activeFg: preset == AppThemePresetV23.cinema ||
                                        preset == AppThemePresetV23.amoled
                                    ? const Color(0xFF080A14)
                                    : Colors.white,
                                style: style,
                                subtleBg: subtleBg,
                                onTap: controller.toggleNightMode,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _ToggleTileV31(
                                key: const Key('chip_audio_only_v20'),
                                icon: controller.audioOnlyEnabled
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                                label: controller.audioOnlyEnabled
                                    ? 'เปิดหน้าจอคืน'
                                    : 'ดับจอ ฟังเสียง',
                                active: controller.audioOnlyEnabled,
                                activeColor: tokens.cyanGlow,
                                activeFg: preset == AppThemePresetV23.graphite
                                    ? Colors.white
                                    : const Color(0xFF080A14),
                                style: style,
                                subtleBg: subtleBg,
                                onTap: controller.toggleAudioOnly,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Card 2: Sound Tuning (Theme-Adaptive Selector + Switch)
                  _ThemedCardV31(
                    style: style,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.graphic_eq_rounded, size: 18, color: tokens.cyanGlow),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'จูนเสียงทีวี (DTS / Dolby)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: fg,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (style.useSegmentedTrack)
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.34),
                              borderRadius: BorderRadius.circular(style.buttonRadius),
                              border: Border.all(color: dividerColor, width: 0.8),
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
                                    child: _SoundOptionV31(
                                      key: Key('chip_sound_${item.$1.name}_v20'),
                                      label: item.$2,
                                      selected: controller.soundPreset == item.$1,
                                      preset: preset,
                                      style: style,
                                      tokens: tokens,
                                      subtleBg: subtleBg,
                                      onTap: () => controller.applySoundPreset(item.$1),
                                    ),
                                  ),
                              ],
                            ),
                          )
                        else
                          Row(
                            children: [
                              for (final item in const [
                                (SoundPresetV20.standard, 'มาตรฐาน'),
                                (SoundPresetV20.cinema, 'ดูหนัง'),
                                (SoundPresetV20.voice, 'พูดชัด'),
                                (SoundPresetV20.music, 'เพลง'),
                              ])
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: item.$1 == SoundPresetV20.music ? 0 : 6,
                                    ),
                                    child: _SoundOptionV31(
                                      key: Key('chip_sound_${item.$1.name}_v20'),
                                      label: item.$2,
                                      selected: controller.soundPreset == item.$1,
                                      preset: preset,
                                      style: style,
                                      tokens: tokens,
                                      subtleBg: subtleBg,
                                      onTap: () => controller.applySoundPreset(item.$1),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        const SizedBox(height: 12),
                        Divider(height: 1, color: dividerColor),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'จูนเสียงอัตโนมัติตามแอปที่เปิด',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: fg,
                                ),
                              ),
                            ),
                            _ThemedSwitchV31(
                              key: const Key('switch_auto_sound_v20'),
                              activeColor: preset == AppThemePresetV23.cinema
                                  ? tokens.cyanGlow
                                  : tokens.onlineGreen,
                              preset: preset,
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

                  // Primary Action: Speed Boost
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
                          borderRadius: BorderRadius.circular(style.buttonRadius),
                          gradient: tokens.accentGradient,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              size: 20,
                              color: preset == AppThemePresetV23.graphite
                                  ? Colors.white
                                  : const Color(0xFF080A14),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                controller.isBoostingTv
                                    ? 'กำลังล้างแคชและคืน RAM...'
                                    : 'เร่งความเร็วทีวี (ล้างแคช + คืน RAM)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: preset == AppThemePresetV23.graphite
                                      ? Colors.white
                                      : const Color(0xFF080A14),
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
                  _ThemedCardV31(
                    style: style,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.bedtime_rounded, size: 18, color: tokens.purpleGlow),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ตั้งเวลาปิดทีวี',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: fg,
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
                                  child: _GlassPillButtonV31(
                                    key: Key('btn_sleep_${mins}_v12'),
                                    label: '$mins นาที',
                                    style: style,
                                    subtleBg: subtleBg,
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
                                style: TextStyle(color: fg, fontSize: 14),
                                decoration: InputDecoration(
                                  labelText: 'ชั่วโมง',
                                  hintText: '0',
                                  isDense: true,
                                  filled: true,
                                  fillColor: subtleBg,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(style.buttonRadius),
                                    borderSide: BorderSide(color: dividerColor),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(style.buttonRadius),
                                    borderSide: BorderSide(color: dividerColor),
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
                                style: TextStyle(color: fg, fontSize: 14),
                                decoration: InputDecoration(
                                  labelText: 'นาที',
                                  hintText: '45',
                                  isDense: true,
                                  filled: true,
                                  fillColor: subtleBg,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(style.buttonRadius),
                                    borderSide: BorderSide(color: dividerColor),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(style.buttonRadius),
                                    borderSide: BorderSide(color: dividerColor),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              key: const Key('btn_start_sleep_v12'),
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.cyanGlow,
                                foregroundColor: preset == AppThemePresetV23.graphite
                                    ? Colors.white
                                    : const Color(0xFF080A14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(style.buttonRadius),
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
                          _FooterRowV31(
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

                  // Card 4: 4-Theme Selector
                  _ThemedCardV31(
                    style: style,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.palette_rounded, size: 18, color: tokens.cyanGlow),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ธีมและหน้าตาแอป (4 สไตล์)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: fg,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (final item in AppThemePresetV23.values) ...[
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: item == AppThemePresetV23.values.last ? 0 : 6,
                                  ),
                                  child: GestureDetector(
                                    key: Key('btn_theme_${item.name}_v23'),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      controller.setThemePreset(item);
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(style.buttonRadius),
                                        color: preset == item
                                            ? item.accentSwatch.withValues(alpha: 0.22)
                                            : subtleBg,
                                        border: Border.all(
                                          color: preset == item
                                              ? item.accentSwatch
                                              : dividerColor,
                                          width: preset == item ? 1.5 : 0.8,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 20,
                                            height: 20,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: item.bgSwatch,
                                              border: Border.all(
                                                color: item.accentSwatch,
                                                width: 2.5,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              item.label,
                                              maxLines: 1,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: preset == item
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: fg,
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

                  // Card 5: APK Installer & Update Check
                  _ThemedCardV31(
                    style: style,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Column(
                      children: [
                        _FooterRowV31(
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
                        Divider(height: 1, color: dividerColor),
                        _FooterRowV31(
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
        );

        return ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(style.sheetRadius)),
          child: preset == AppThemePresetV23.graphite
              ? BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: sheetContent,
                )
              : sheetContent,
        );
      },
    );
  }
}

class _ThemedCardV31 extends StatelessWidget {
  const _ThemedCardV31({
    required this.style,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final _SheetStyleV31 style;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: style.cardFill,
        borderRadius: BorderRadius.circular(style.cardRadius),
        border: Border.all(color: style.cardBorder, width: 0.9),
      ),
      child: child,
    );
  }
}

class _CapsuleBrightnessSliderV31 extends StatelessWidget {
  const _CapsuleBrightnessSliderV31({
    super.key,
    required this.value,
    required this.preset,
    required this.tokens,
    required this.onChanged,
  });

  final int value;
  final AppThemePresetV23 preset;
  final RemoteThemeColorsV2 tokens;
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
    final isCinema = preset == AppThemePresetV23.cinema;
    final radius = isCinema ? 14.0 : 22.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          key: const Key('brightness_capsule_v30'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _updateFromLocalX(d.localPosition.dx, width),
          onHorizontalDragUpdate: (d) => _updateFromLocalX(d.localPosition.dx, width),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.36),
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: isCinema
                      ? tokens.cyanGlow.withValues(alpha: 0.45)
                      : Colors.white.withValues(alpha: 0.16),
                  width: 0.8,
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
                        gradient: isCinema ? tokens.accentGradient : null,
                        color: isCinema ? null : Colors.white.withValues(alpha: 0.90),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 14),
                    child: Icon(
                      Icons.wb_sunny_rounded,
                      size: 19,
                      color: fraction > 0.14
                          ? const Color(0xFF14110D)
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

class _SlimBrightnessSliderV31 extends StatelessWidget {
  const _SlimBrightnessSliderV31({
    super.key,
    required this.value,
    required this.preset,
    required this.tokens,
    required this.onChanged,
  });

  final int value;
  final AppThemePresetV23 preset;
  final RemoteThemeColorsV2 tokens;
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
    final trackHeight = preset == AppThemePresetV23.amoled ? 6.0 : 8.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          key: const Key('brightness_slim_v30'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _updateFromLocalX(d.localPosition.dx, width),
          onHorizontalDragUpdate: (d) => _updateFromLocalX(d.localPosition.dx, width),
          child: SizedBox(
            height: 44,
            child: Stack(
              alignment: Alignment.centerLeft,
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    height: trackHeight,
                    width: double.infinity,
                    color: tokens.controlFill,
                    alignment: Alignment.centerLeft,
                    child: AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 90),
                      curve: Curves.easeOut,
                      widthFactor: fraction,
                      child: Container(
                        decoration: BoxDecoration(gradient: tokens.accentGradient),
                      ),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 90),
                  curve: Curves.easeOut,
                  left: (fraction * width - 8).clamp(0.0, (width - 16).clamp(0.0, width)),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: preset == AppThemePresetV23.amoled
                          ? BoxShape.rectangle
                          : BoxShape.circle,
                      borderRadius: preset == AppThemePresetV23.amoled
                          ? BorderRadius.circular(4)
                          : null,
                      color: Colors.white,
                      border: preset == AppThemePresetV23.amoled
                          ? Border.all(color: tokens.cyanGlow, width: 1.5)
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StepButtonV31 extends StatelessWidget {
  const _StepButtonV31({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.style,
    required this.subtleBg,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final _SheetStyleV31 style;
  final Color subtleBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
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
            shape: style.useRoundedRectStepBtn ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: style.useRoundedRectStepBtn
                ? BorderRadius.circular(style.buttonRadius)
                : null,
            color: subtleBg,
            border: Border.all(color: style.cardBorder, width: 0.9),
          ),
          child: Icon(icon, size: 18, color: tokens.primaryText),
        ),
      ),
    );
  }
}

class _ToggleTileV31 extends StatelessWidget {
  const _ToggleTileV31({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.activeFg,
    required this.style,
    required this.subtleBg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final Color activeFg;
  final _SheetStyleV31 style;
  final Color subtleBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final fg = active ? activeFg : tokens.primaryText;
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
          borderRadius: BorderRadius.circular(style.buttonRadius),
          color: active ? activeColor : subtleBg,
          border: Border.all(
            color: active ? activeColor : style.cardBorder,
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: fg),
            const SizedBox(width: 7),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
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

class _SoundOptionV31 extends StatelessWidget {
  const _SoundOptionV31({
    super.key,
    required this.label,
    required this.selected,
    required this.preset,
    required this.style,
    required this.tokens,
    required this.subtleBg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final AppThemePresetV23 preset;
  final _SheetStyleV31 style;
  final RemoteThemeColorsV2 tokens;
  final Color subtleBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final useGradientSelected = !style.useSegmentedTrack;
    final selectedFg = useGradientSelected
        ? const Color(0xFF080A14)
        : (preset == AppThemePresetV23.cinema ? const Color(0xFF080A14) : Colors.white);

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
          borderRadius: BorderRadius.circular(style.useSegmentedTrack ? 11 : style.buttonRadius),
          gradient: (selected && useGradientSelected) ? tokens.accentGradient : null,
          color: selected
              ? (useGradientSelected
                  ? null
                  : (preset == AppThemePresetV23.cinema
                      ? tokens.cyanGlow
                      : Colors.white.withValues(alpha: 0.22)))
              : (style.useSegmentedTrack ? Colors.transparent : subtleBg),
          border: style.useSegmentedTrack
              ? null
              : Border.all(
                  color: selected ? Colors.transparent : style.cardBorder,
                  width: 0.8,
                ),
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
                color: selected ? selectedFg : tokens.mutedText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassPillButtonV31 extends StatelessWidget {
  const _GlassPillButtonV31({
    super.key,
    required this.label,
    required this.style,
    required this.subtleBg,
    required this.onTap,
  });

  final String label;
  final _SheetStyleV31 style;
  final Color subtleBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(style.buttonRadius),
          color: subtleBg,
          border: Border.all(color: style.cardBorder, width: 0.8),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: tokens.primaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterRowV31 extends StatelessWidget {
  const _FooterRowV31({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.labelColor,
    this.showChevron = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? labelColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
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
              Icon(icon, size: 20, color: iconColor ?? tokens.primaryText),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: labelColor ?? tokens.primaryText,
                  ),
                ),
              ),
              if (showChevron)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: tokens.mutedText.withValues(alpha: 0.65),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemedSwitchV31 extends StatelessWidget {
  const _ThemedSwitchV31({
    super.key,
    required this.value,
    required this.activeColor,
    required this.preset,
    required this.onChanged,
  });

  final bool value;
  final Color activeColor;
  final AppThemePresetV23 preset;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isAngular = preset == AppThemePresetV23.amoled;
    final trackRadius = isAngular ? 6.0 : 15.0;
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
            borderRadius: BorderRadius.circular(trackRadius),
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
                shape: isAngular ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: isAngular ? BorderRadius.circular(4) : null,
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

class PowerMenuSheetV31 extends StatelessWidget {
  const PowerMenuSheetV31({super.key, required this.controller});

  final RemoteControllerV13 controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
        final preset = controller.themePreset;
        final style = _SheetStyleV31.of(preset, tokens);
        final fg = tokens.primaryText;
        final dividerColor = preset == AppThemePresetV23.amoled
            ? tokens.cyanGlow.withValues(alpha: 0.22)
            : (preset == AppThemePresetV23.cinema
                ? tokens.cyanGlow.withValues(alpha: 0.24)
                : Colors.white.withValues(alpha: 0.10));

        final content = Container(
          key: const Key('sheet_power_menu_v31'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [style.sheetTop, style.sheetBottom],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(style.sheetRadius)),
            border: Border(
              top: BorderSide(color: style.sheetTopBorder, width: 1.0),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4.5,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: preset == AppThemePresetV23.amoled ||
                                preset == AppThemePresetV23.cinema
                            ? tokens.cyanGlow.withValues(alpha: 0.55)
                            : fg.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Icon(Icons.power_settings_new_rounded, size: 20, color: tokens.powerRed),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'ตัวเลือกปิดเครื่องทีวี',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).pop();
                        },
                        icon: Icon(Icons.close_rounded, color: tokens.mutedText, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _ThemedCardV31(
                    style: style,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Column(
                      children: [
                        _FooterRowV31(
                          key: const Key('btn_power_sleep_v31'),
                          icon: Icons.bedtime_rounded,
                          iconColor: tokens.cyanGlow,
                          label: 'พักเครื่อง / ปิดหน้าจอ (Sleep)',
                          onTap: () {
                            controller.sendKey(
                              RemoteKeyCodeV4.power,
                              irFallback: IrAction.power,
                            );
                            Navigator.of(context).pop();
                          },
                        ),
                        Divider(height: 1, color: dividerColor),
                        _FooterRowV31(
                          key: const Key('btn_power_screen_off_v31'),
                          icon: controller.audioOnlyEnabled
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                          iconColor: tokens.purpleGlow,
                          label: controller.audioOnlyEnabled
                              ? 'เปิดหน้าจอทีวีคืน'
                              : 'ดับจอ ฟังเสียง (Screen Off)',
                          onTap: () {
                            controller.toggleAudioOnly();
                            Navigator.of(context).pop();
                          },
                        ),
                        Divider(height: 1, color: dividerColor),
                        _FooterRowV31(
                          key: const Key('btn_power_reboot_v31'),
                          icon: Icons.restart_alt_rounded,
                          iconColor: tokens.warningAmber,
                          label: 'รีสตาร์ททีวี (Reboot)',
                          onTap: () {
                            controller.rebootTv();
                            Navigator.of(context).pop();
                          },
                        ),
                        Divider(height: 1, color: dividerColor),
                        _FooterRowV31(
                          key: const Key('btn_power_shutdown_v31'),
                          icon: Icons.power_off_rounded,
                          iconColor: tokens.powerRed,
                          label: 'ปิดเครื่องสนิท (Power Off)',
                          labelColor: tokens.powerRed,
                          onTap: () {
                            controller.shutdownTv();
                            Navigator.of(context).pop();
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

        return ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(style.sheetRadius)),
          child: preset == AppThemePresetV23.graphite
              ? BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: content,
                )
              : content,
        );
      },
    );
  }
}
