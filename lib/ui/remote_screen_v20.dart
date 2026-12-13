import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../protocol/ir_patterns.dart';
import '../protocol/remote_codec_v4.dart';
import '../state/remote_controller_v13.dart';
import '../theme/app_theme_v2.dart';
import 'widgets/app_shortcuts_grid_v16.dart';
import 'widgets/discovery_pairing_sheet_v13.dart';
import 'widgets/touchpad_control_v20.dart';
import 'widgets/update_dialog_v13.dart';
import 'widgets/utility_sheets_v2.dart';
import 'widgets/utility_sheets_v34.dart';

class RemoteScreenV20 extends StatefulWidget {
  const RemoteScreenV20({super.key, required this.controller});

  final RemoteControllerV13 controller;

  @override
  State<RemoteScreenV20> createState() => _RemoteScreenV20State();
}

class _RemoteScreenV20State extends State<RemoteScreenV20> {
  static const double _volSwipeStepPx = 16.0;
  static const Duration _volDrainInterval = Duration(milliseconds: 95);
  static const int _maxPendingVolLead = 2;

  bool _updateDialogOpen = false;
  int? _shownUpdateVersionCode;

  bool _isDraggingVol = false;
  int? _draggingBacklight;
  int? _syncedVolLevel;
  double _fallbackVolFraction = 0.5;
  double _volDragAccX = 0;
  int _pendingVolSteps = 0;
  Timer? _volDrainTimer;
  Timer? _volReleaseTimer;

  RemoteControllerV13 get controller => widget.controller;

  int get _effectiveVolMax =>
      (controller.volumeMax == null || controller.volumeMax == 0) ? 100 : controller.volumeMax!;

  @override
  void initState() {
    super.initState();
    controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowUpdateDialog();
      unawaited(controller.refreshTvStatus());
    });
  }

  @override
  void didUpdateWidget(covariant RemoteScreenV20 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    _volDrainTimer?.cancel();
    _volReleaseTimer?.cancel();
    controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    _maybeShowUpdateDialog();
    if (!_isDraggingVol &&
        _syncedVolLevel != null &&
        _pendingVolSteps == 0 &&
        controller.volumeLevel == _syncedVolLevel) {
      _volReleaseTimer?.cancel();
      if (mounted) {
        setState(() => _syncedVolLevel = null);
      }
    }
  }

  void _sendOneVolStep(bool isUp) {
    HapticFeedback.selectionClick();
    controller.sendKey(
      isUp ? RemoteKeyCodeV4.volumeUp : RemoteKeyCodeV4.volumeDown,
      irFallback: isUp ? IrAction.volumeUp : IrAction.volumeDown,
    );
    if (!mounted) return;
    final maxVol = _effectiveVolMax;
    setState(() {
      if (controller.volumeLevel != null) {
        final base = _syncedVolLevel ?? controller.volumeLevel!;
        _syncedVolLevel = (base + (isUp ? 1 : -1)).clamp(0, maxVol);
      } else {
        _fallbackVolFraction =
            (_fallbackVolFraction + (isUp ? 0.04 : -0.04)).clamp(0.0, 1.0);
      }
    });
    if (!_isDraggingVol) {
      _scheduleVolRelease();
    }
  }

  void _scheduleVolRelease() {
    _volReleaseTimer?.cancel();
    _volReleaseTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted || _isDraggingVol || _pendingVolSteps != 0) return;
      setState(() => _syncedVolLevel = null);
    });
  }

  void _ensureVolDrainTimer() {
    if (_volDrainTimer != null && _volDrainTimer!.isActive) return;
    if (_pendingVolSteps == 0) return;

    final firstUp = _pendingVolSteps > 0;
    _pendingVolSteps += firstUp ? -1 : 1;
    _sendOneVolStep(firstUp);

    if (_pendingVolSteps == 0) return;
    _volDrainTimer = Timer.periodic(_volDrainInterval, (timer) {
      if (!mounted || _pendingVolSteps == 0) {
        timer.cancel();
        _volDrainTimer = null;
        return;
      }
      final up = _pendingVolSteps > 0;
      _pendingVolSteps += up ? -1 : 1;
      _sendOneVolStep(up);
      if (_pendingVolSteps == 0) {
        timer.cancel();
        _volDrainTimer = null;
      }
    });
  }

  void _onVolDragStart() {
    _volReleaseTimer?.cancel();
    _volDragAccX = 0;
    setState(() {
      _isDraggingVol = true;
      if (controller.volumeLevel != null) {
        _syncedVolLevel ??= controller.volumeLevel!;
      }
    });
  }

  void _onVolDragUpdate(double dx) {
    _volDragAccX += dx;
    var queued = false;
    while (_volDragAccX >= _volSwipeStepPx) {
      _volDragAccX -= _volSwipeStepPx;
      if (_pendingVolSteps < _maxPendingVolLead) {
        _pendingVolSteps++;
        queued = true;
      }
    }
    while (_volDragAccX <= -_volSwipeStepPx) {
      _volDragAccX += _volSwipeStepPx;
      if (_pendingVolSteps > -_maxPendingVolLead) {
        _pendingVolSteps--;
        queued = true;
      }
    }
    if (queued) {
      _ensureVolDrainTimer();
    }
  }

  void _onVolDragEnd() {
    _volDragAccX = 0;
    setState(() => _isDraggingVol = false);
    _scheduleVolRelease();
  }

  void _maybeShowUpdateDialog() {
    if (!mounted || _updateDialogOpen) return;
    final update = controller.availableUpdate;
    if (update == null) {
      _shownUpdateVersionCode = null;
      return;
    }
    if (_shownUpdateVersionCode == update.versionCode) return;

    _updateDialogOpen = true;
    _shownUpdateVersionCode = update.versionCode;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _updateDialogOpen = false;
        return;
      }
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: 0.72),
        builder: (dialogContext) => UpdateDialogV13(
          controller: controller,
          update: update,
          onLater: () {
            controller.dismissUpdateBanner();
            Navigator.of(dialogContext).pop();
          },
        ),
      );
      _updateDialogOpen = false;
      if (controller.availableUpdate?.versionCode == update.versionCode) {
        controller.dismissUpdateBanner();
      }
    });
  }

  void _openDiscoverySheet(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DiscoveryPairingSheetV13(controller: controller),
    );
  }

  void _openKeyboardSheet(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KeyboardInputSheetV2(
        onSendText: controller.sendText,
        onBackspace: controller.sendBackspace,
        onEnter: controller.sendEnter,
        onPasteYoutube: controller.handleSharedText,
      ),
    );
  }

  void _openQuickTools(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickToolsSheetV34(controller: controller),
    );
  }

  void _openPowerMenu(BuildContext context) {
    HapticFeedback.heavyImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PowerMenuSheetV34(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final statusDotColor = switch (controller.status) {
          ConnectionStatusV13.connected =>
            controller.isTvOn ? tokens.onlineGreen : tokens.warningAmber,
          ConnectionStatusV13.connecting ||
          ConnectionStatusV13.scanning ||
          ConnectionStatusV13.pairing =>
            tokens.warningAmber,
          ConnectionStatusV13.offline => tokens.mutedText,
        };

        final headerHeadline = controller.status == ConnectionStatusV13.connected && controller.isTvOn
            ? 'กำลังเปิด ${controller.currentAppTitle}'
            : controller.activeTv == null
                ? 'แตะสถานะเพื่อจับคู่'
                : controller.activeTv!.displayName;

        final volMax = _effectiveVolMax;
        final activeVolLevel = _syncedVolLevel ?? controller.volumeLevel;
        final displayVolFraction = activeVolLevel != null
            ? (activeVolLevel / volMax).clamp(0.0, 1.0)
            : _fallbackVolFraction;
        final displayVolShort = activeVolLevel != null ? '$activeVolLevel' : 'เสียง';
        final displayBacklight =
            (_draggingBacklight ?? controller.tvBacklight ?? 100).clamp(0, 100);
        final bannerMsg = controller.errorMessage ?? controller.thaiStatusNotice;

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  tokens.bgTop,
                  tokens.bgMid,
                  tokens.bgBottom,
                ],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availHeight = (constraints.maxHeight - 28).clamp(0.0, double.infinity);
                  final touchpadHeight = (availHeight - 540).clamp(210.0, 252.0);
                  final preset = controller.themePreset;
                  final useFloatingDock =
                      preset == AppThemePresetV23.graphite ||
                      preset == AppThemePresetV23.cinema;
                  final double? dockButtonRadius = switch (preset) {
                    AppThemePresetV23.cinema => 16,
                    AppThemePresetV23.amoled => 12,
                    _ => null,
                  };

                  final dockRow = Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _RoundActionV20(
                        key: const Key('btn_back_v12'),
                        icon: Icons.undo_rounded,
                        label: 'ย้อนกลับ',
                        cornerRadius: dockButtonRadius,
                        onTap: () => controller.sendKey(
                          RemoteKeyCodeV4.back,
                          irFallback: IrAction.back,
                        ),
                      ),
                      _RoundActionV20(
                        key: const Key('btn_home_v12'),
                        icon: Icons.home_rounded,
                        label: 'หน้าหลัก',
                        cornerRadius: dockButtonRadius,
                        onTap: () => controller.sendKey(
                          RemoteKeyCodeV4.home,
                          irFallback: IrAction.home,
                        ),
                      ),
                      _RoundActionV20(
                        key: const Key('btn_voice_v12'),
                        icon: controller.isVoiceListening
                            ? Icons.graphic_eq_rounded
                            : Icons.mic_rounded,
                        label: controller.isVoiceListening ? 'กำลังฟัง...' : 'สั่งด้วยเสียง',
                        highlighted: true,
                        cornerRadius: dockButtonRadius,
                        activeAlert: controller.isVoiceListening,
                        onTap: () => controller.toggleVoiceSearch(),
                      ),
                      _RoundActionV20(
                        key: const Key('btn_keyboard_v12'),
                        icon: Icons.keyboard_alt_outlined,
                        label: 'พิมพ์',
                        cornerRadius: dockButtonRadius,
                        onTap: () => _openKeyboardSheet(context),
                      ),
                      _RoundActionV20(
                        key: const Key('btn_play_pause_v12'),
                        icon: Icons.play_arrow_rounded,
                        cornerRadius: dockButtonRadius,
                        iconWidget: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.play_arrow_rounded, size: 17),
                            Transform.translate(
                              offset: const Offset(-2, 0),
                              child: const Icon(Icons.pause_rounded, size: 16),
                            ),
                          ],
                        ),
                        label: 'เล่น/หยุด',
                        onTap: () => controller.sendPlayPause(),
                      ),
                    ],
                  );

                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: availHeight,
                          maxWidth: 440,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                              // TOP ZONE: Compact single-row Header + Status + Settings + Tools + Power
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'รีโมททีวี',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall
                                                  ?.copyWith(color: tokens.mutedText),
                                            ),
                                            Text(
                                              headerHeadline,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Semantics(
                                        button: true,
                                        label: 'สถานะการเชื่อมต่อทีวี ${controller.connectionBadgeThai}',
                                        child: Material(
                                          color: tokens.glassFill,
                                          shape: StadiumBorder(side: BorderSide(color: tokens.glassBorder)),
                                          child: InkWell(
                                            key: const Key('btn_tv_selector_v12'),
                                            customBorder: const StadiumBorder(),
                                            onTap: () => _openDiscoverySheet(context),
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(minHeight: 36),
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      width: 7,
                                                      height: 7,
                                                      decoration: BoxDecoration(
                                                        color: statusDotColor,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      controller.connectionBadgeThai,
                                                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                                            fontWeight: FontWeight.w700,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      _CompactTopCircleV20(
                                        key: const Key('btn_settings_v12'),
                                        icon: Icons.settings_outlined,
                                        label: 'ตั้งค่าทีวี',
                                        onTap: controller.openTvSettings,
                                      ),
                                      const SizedBox(width: 6),
                                      _CompactTopCircleV20(
                                        key: const Key('btn_more_tools_v12'),
                                        icon: Icons.tune_rounded,
                                        label: 'เครื่องมือเพิ่มเติม',
                                        onTap: () => _openQuickTools(context),
                                      ),
                                      const SizedBox(width: 6),
                                      Semantics(
                                        button: true,
                                        label: 'เปิดหรือปิดทีวี กดค้างเพื่อเปิดเมนูตัวเลือกปิดเครื่อง',
                                        child: Material(
                                          color: tokens.powerRed.withValues(alpha: 0.14),
                                          shape: CircleBorder(
                                            side: BorderSide(color: tokens.powerRed, width: 1.5),
                                          ),
                                          child: InkWell(
                                            key: const Key('btn_power_v12'),
                                            customBorder: const CircleBorder(),
                                            onTap: () {
                                              HapticFeedback.heavyImpact();
                                              controller.sendKey(
                                                RemoteKeyCodeV4.power,
                                                irFallback: IrAction.power,
                                              );
                                            },
                                            onLongPress: () => _openPowerMenu(context),
                                            child: SizedBox(
                                              width: 40,
                                              height: 40,
                                              child: Icon(
                                                Icons.power_settings_new_rounded,
                                                color: tokens.powerRed,
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  if (controller.sleepTimerRemaining != null) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      key: const Key('banner_sleep_timer_v12'),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: tokens.purpleGlow.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: tokens.purpleGlow),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(Icons.bedtime_rounded, size: 16, color: tokens.cyanGlow),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'ปิดทีวีอัตโนมัติใน ${controller.sleepTimerFormatted}',
                                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          InkWell(
                                            key: const Key('btn_cancel_sleep_banner_v12'),
                                            borderRadius: BorderRadius.circular(8),
                                            onTap: () {
                                              HapticFeedback.lightImpact();
                                              controller.cancelSleepTimer();
                                            },
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              child: Text(
                                                'ยกเลิก',
                                                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                                      color: tokens.powerRed,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],

                                  if (bannerMsg != null) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: (controller.errorMessage != null
                                                ? tokens.powerRed
                                                : tokens.warningAmber)
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: controller.errorMessage != null
                                              ? tokens.powerRed
                                              : tokens.warningAmber,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.info_outline_rounded,
                                            size: 16,
                                            color: controller.errorMessage != null
                                                ? tokens.powerRed
                                                : tokens.warningAmber,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              bannerMsg,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context).textTheme.bodySmall,
                                            ),
                                          ),
                                          if (controller.errorMessage != null)
                                            IconButton(
                                              tooltip: 'ปิดข้อความ',
                                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                              padding: EdgeInsets.zero,
                                              onPressed: () {
                                                HapticFeedback.lightImpact();
                                                controller.clearError();
                                              },
                                              icon: const Icon(Icons.close_rounded, size: 16),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],

                                ],
                              ),

                              // SECTION 2: 3x2 App Cards Grid (2 swipeable pages = 12 apps)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: AppShortcutsGridV16(
                                  shortcuts: controller.shortcuts,
                                  activePackage: controller.currentAppPackage,
                                  onLaunch: controller.launchApp,
                                  onSwap: controller.swapShortcuts,
                                ),
                              ),

                              // SECTION 3: Compact Control Center Deck (Vertical Volume & Brightness + 3 Quick Pills)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SizedBox(
                                  key: const Key('control_center_deck_v34'),
                                  height: 122,
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        flex: 11,
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(
                                              child: _VerticalControlCapsuleV34(
                                                key: const Key('vol_cc_capsule_v34'),
                                                preset: preset,
                                                tokens: tokens,
                                                fraction: displayVolFraction,
                                                valueText: displayVolShort,
                                                icon: controller.volumeMuted
                                                    ? Icons.volume_off_rounded
                                                    : Icons.volume_up_rounded,
                                                semanticLabel: 'ระดับเสียงทีวี $displayVolShort ปัดขึ้นลงเพื่อปรับเสียง',
                                                isActiveDrag: _isDraggingVol,
                                                onVerticalDragStart: _onVolDragStart,
                                                onVerticalDragDelta: (dy) => _onVolDragUpdate(-dy),
                                                onVerticalDragEnd: _onVolDragEnd,
                                                onTapFraction: (f) => _sendOneVolStep(f >= 0.5),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _VerticalControlCapsuleV34(
                                                key: const Key('brightness_cc_capsule_v34'),
                                                preset: preset,
                                                tokens: tokens,
                                                fraction: displayBacklight / 100.0,
                                                valueText: '$displayBacklight%',
                                                icon: Icons.wb_sunny_rounded,
                                                semanticLabel: 'ความสว่างหน้าจอทีวี $displayBacklight เปอร์เซ็นต์ ปัดขึ้นลงเพื่อปรับแสง',
                                                isActiveDrag: _draggingBacklight != null,
                                                onTapFraction: (f) {
                                                  final stepped = (((f * 100).round() / 5).round() * 5).clamp(0, 100);
                                                  HapticFeedback.selectionClick();
                                                  setState(() => _draggingBacklight = null);
                                                  controller.setTvBacklight(stepped);
                                                },
                                                onDragFraction: (f) {
                                                  final stepped = (((f * 100).round() / 5).round() * 5).clamp(0, 100);
                                                  if (_draggingBacklight != stepped) {
                                                    HapticFeedback.selectionClick();
                                                    setState(() => _draggingBacklight = stepped);
                                                  }
                                                },
                                                onVerticalDragEnd: () {
                                                  final committed = _draggingBacklight;
                                                  if (committed != null) {
                                                    setState(() => _draggingBacklight = null);
                                                    controller.setTvBacklight(committed);
                                                  }
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        flex: 13,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(
                                              child: _ControlCenterPillV34(
                                                key: const Key('chip_night_mode_v20'),
                                                preset: preset,
                                                tokens: tokens,
                                                icon: Icons.nights_stay_rounded,
                                                label: 'โหมดกลางคืน',
                                                active: controller.nightModeEnabled,
                                                activeColor: preset == AppThemePresetV23.cinema ||
                                                        preset == AppThemePresetV23.amoled
                                                    ? tokens.cyanGlow
                                                    : const Color(0xFF5E5CE6),
                                                activeFg: preset == AppThemePresetV23.cinema ||
                                                        preset == AppThemePresetV23.amoled
                                                    ? const Color(0xFF080A14)
                                                    : Colors.white,
                                                onTap: controller.toggleNightMode,
                                              ),
                                            ),
                                            const SizedBox(height: 7),
                                            Expanded(
                                              child: _ControlCenterPillV34(
                                                key: const Key('chip_audio_only_v20'),
                                                preset: preset,
                                                tokens: tokens,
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
                                                onTap: controller.toggleAudioOnly,
                                              ),
                                            ),
                                            const SizedBox(height: 7),
                                            Expanded(
                                              child: _ControlCenterPillV34(
                                                key: const Key('btn_mute_v12'),
                                                preset: preset,
                                                tokens: tokens,
                                                icon: controller.volumeMuted
                                                    ? Icons.volume_up_rounded
                                                    : Icons.volume_off_rounded,
                                                label: controller.volumeMuted
                                                    ? 'เปิดเสียง'
                                                    : 'ปิดเสียง',
                                                active: controller.volumeMuted,
                                                activeColor: tokens.powerRed,
                                                activeFg: Colors.white,
                                                onTap: () => controller.sendKey(RemoteKeyCodeV4.volumeMute),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // SECTION 5: Theme-Adaptive Touchpad
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: TouchpadControlV20(
                                  themePreset: preset,
                                  height: touchpadHeight,
                                  onKeyTap: (keyCode, irAction) =>
                                      controller.sendKey(keyCode, irFallback: irAction),
                                  onKeyHoldStart: (keyCode) {
                                    if (controller.controlMode == ControlModeV13.ir &&
                                        controller.hasIr) {
                                      controller.sendIr(IrAction.ok);
                                    } else {
                                      controller.sendKey(
                                        keyCode,
                                        direction: RemoteDirectionV4.startLong,
                                      );
                                    }
                                  },
                                  onKeyHoldEnd: (keyCode) {
                                    if (controller.controlMode != ControlModeV13.ir) {
                                      controller.sendKey(
                                        keyCode,
                                        direction: RemoteDirectionV4.endLong,
                                      );
                                    }
                                  },
                                ),
                              ),

                              // SECTION 6: Bottom 5-Button Dock
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: useFloatingDock
                                    ? Container(
                                        key: const Key('dock_floating_glass_v25'),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: tokens.glassFill,
                                          borderRadius: BorderRadius.circular(
                                            preset == AppThemePresetV23.cinema ? 22 : 30,
                                          ),
                                          border: Border.all(
                                            color: tokens.glassBorder,
                                            width: 0.9,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.28),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: dockRow,
                                      )
                                    : dockRow,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CompactTopCircleV20 extends StatelessWidget {
  const _CompactTopCircleV20({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: tokens.glassFill,
        shape: CircleBorder(side: BorderSide(color: tokens.glassBorder)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 19),
          ),
        ),
      ),
    );
  }
}

class _RoundActionV20 extends StatelessWidget {
  const _RoundActionV20({
    super.key,
    required this.icon,
    this.iconWidget,
    required this.label,
    required this.onTap,
    this.highlighted = false,
    this.activeAlert = false,
    this.cornerRadius,
  });

  final IconData icon;
  final Widget? iconWidget;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;
  final bool activeAlert;
  final double? cornerRadius;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final fgColor = activeAlert
        ? Colors.white
        : (highlighted
            ? (tokens.isLight ? Colors.white : const Color(0xFF080A14))
            : tokens.primaryText);
    const activeGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFF4D6D), Color(0xFFFF1E56)],
    );
    final isRoundedRect = cornerRadius != null;
    final ShapeBorder btnShape = isRoundedRect
        ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(cornerRadius!))
        : const CircleBorder();
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: highlighted ? 56 : 50,
              height: highlighted ? 56 : 50,
              decoration: BoxDecoration(
                shape: isRoundedRect ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: isRoundedRect ? BorderRadius.circular(cornerRadius!) : null,
                gradient: activeAlert
                    ? activeGradient
                    : (highlighted ? tokens.accentGradient : null),
                color: highlighted ? null : tokens.glassFill,
                border: highlighted ? null : Border.all(color: tokens.glassBorder),
              ),
              child: Material(
                color: Colors.transparent,
                shape: btnShape,
                child: InkWell(
                  customBorder: btnShape,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onTap();
                  },
                  child: Center(
                    child: IconTheme(
                      data: IconThemeData(color: fgColor),
                      child: iconWidget ?? Icon(icon, size: 22),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: activeAlert ? const Color(0xFFFF6B8B) : tokens.mutedText,
                    fontWeight: activeAlert ? FontWeight.w700 : null,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerticalControlCapsuleV34 extends StatelessWidget {
  const _VerticalControlCapsuleV34({
    super.key,
    required this.preset,
    required this.tokens,
    required this.fraction,
    required this.valueText,
    required this.icon,
    required this.semanticLabel,
    required this.isActiveDrag,
    this.onVerticalDragStart,
    this.onVerticalDragDelta,
    this.onDragFraction,
    this.onVerticalDragEnd,
    this.onTapFraction,
  });

  final AppThemePresetV23 preset;
  final RemoteThemeColorsV2 tokens;
  final double fraction;
  final String valueText;
  final IconData icon;
  final String semanticLabel;
  final bool isActiveDrag;
  final VoidCallback? onVerticalDragStart;
  final ValueChanged<double>? onVerticalDragDelta;
  final ValueChanged<double>? onDragFraction;
  final VoidCallback? onVerticalDragEnd;
  final ValueChanged<double>? onTapFraction;

  @override
  Widget build(BuildContext context) {
    final clamped = fraction.clamp(0.0, 1.0);
    final double radius = switch (preset) {
      AppThemePresetV23.graphite => 20,
      AppThemePresetV23.amoled => 12,
      AppThemePresetV23.cinema => 16,
      AppThemePresetV23.midnight => 18,
    };
    final Color trackBg = switch (preset) {
      AppThemePresetV23.amoled => const Color(0xFF000000),
      AppThemePresetV23.cinema => const Color(0xFF191510),
      AppThemePresetV23.graphite => Colors.white.withValues(alpha: 0.11),
      AppThemePresetV23.midnight => tokens.glassFill,
    };
    final Color borderColor = isActiveDrag
        ? tokens.cyanGlow.withValues(alpha: 0.85)
        : (preset == AppThemePresetV23.amoled
            ? tokens.cyanGlow.withValues(alpha: 0.45)
            : (preset == AppThemePresetV23.cinema
                ? tokens.cyanGlow.withValues(alpha: 0.42)
                : tokens.glassBorder));

    final bool lightFill = preset == AppThemePresetV23.graphite ||
        preset == AppThemePresetV23.amoled ||
        preset == AppThemePresetV23.cinema;
    final Color topTextColor = (clamped > 0.82 && lightFill)
        ? const Color(0xFF14110D)
        : tokens.primaryText.withValues(alpha: 0.92);
    final Color bottomIconColor = (clamped > 0.24 && lightFill)
        ? const Color(0xFF14110D)
        : Colors.white.withValues(alpha: 0.90);

    return Semantics(
      slider: true,
      label: semanticLabel,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final h = constraints.maxHeight;
          double localYToFraction(double dy) => (1.0 - (dy / h)).clamp(0.0, 1.0);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTapUp: (d) {
              if (h > 0 && onTapFraction != null) {
                onTapFraction!(localYToFraction(d.localPosition.dy));
              }
            },
            onVerticalDragStart: (_) => onVerticalDragStart?.call(),
            onVerticalDragUpdate: (d) {
              onVerticalDragDelta?.call(d.delta.dy);
              if (h > 0 && onDragFraction != null) {
                onDragFraction!(localYToFraction(d.localPosition.dy));
              }
            },
            onVerticalDragEnd: (_) => onVerticalDragEnd?.call(),
            onVerticalDragCancel: () => onVerticalDragEnd?.call(),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Container(
                decoration: BoxDecoration(
                  color: trackBg,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: borderColor, width: isActiveDrag ? 1.3 : 0.9),
                ),
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 85),
                      curve: Curves.easeOut,
                      widthFactor: 1.0,
                      heightFactor: clamped,
                      child: Container(
                        decoration: BoxDecoration(
                          color: preset == AppThemePresetV23.graphite
                              ? Colors.white.withValues(alpha: 0.90)
                              : (preset == AppThemePresetV23.amoled ? tokens.cyanGlow : null),
                          gradient: (preset == AppThemePresetV23.midnight ||
                                  preset == AppThemePresetV23.cinema)
                              ? LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: tokens.accentGradient.colors,
                                )
                              : null,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            valueText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: topTextColor,
                            ),
                          ),
                          Icon(icon, size: 19, color: bottomIconColor),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ControlCenterPillV34 extends StatelessWidget {
  const _ControlCenterPillV34({
    super.key,
    required this.preset,
    required this.tokens,
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.activeFg,
    required this.onTap,
  });

  final AppThemePresetV23 preset;
  final RemoteThemeColorsV2 tokens;
  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final Color activeFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double radius = switch (preset) {
      AppThemePresetV23.graphite => 16,
      AppThemePresetV23.amoled => 10,
      AppThemePresetV23.cinema => 12,
      AppThemePresetV23.midnight => 14,
    };
    final Color idleBg = switch (preset) {
      AppThemePresetV23.amoled => const Color(0xFF000000),
      AppThemePresetV23.cinema => const Color(0xFF191510),
      AppThemePresetV23.graphite => Colors.white.withValues(alpha: 0.11),
      AppThemePresetV23.midnight => tokens.glassFill,
    };
    final Color idleBorder = preset == AppThemePresetV23.amoled
        ? tokens.cyanGlow.withValues(alpha: 0.40)
        : (preset == AppThemePresetV23.cinema
            ? tokens.cyanGlow.withValues(alpha: 0.36)
            : tokens.glassBorder);
    final Color fg = active ? activeFg : tokens.primaryText;

    return Semantics(
      button: true,
      toggled: active,
      label: label,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: active ? activeColor : idleBg,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: active ? activeColor : idleBorder,
              width: 0.9,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
