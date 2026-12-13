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
import 'widgets/utility_sheets_v26.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowUpdateDialog());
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
      builder: (_) => QuickToolsSheetV26(controller: controller),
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
        final displayVolLabel = activeVolLevel != null ? 'เสียง $activeVolLevel' : 'ระดับเสียง';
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
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 22).clamp(0.0, double.infinity),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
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
                                        label: 'เปิดหรือปิดทีวี',
                                        child: GestureDetector(
                                          onLongPressStart: (_) {
                                            HapticFeedback.heavyImpact();
                                            if (controller.controlMode == ControlModeV13.ir &&
                                                controller.hasIr) {
                                              controller.sendIr(IrAction.power);
                                            } else {
                                              controller.sendKey(
                                                RemoteKeyCodeV4.power,
                                                direction: RemoteDirectionV4.startLong,
                                              );
                                            }
                                          },
                                          onLongPressEnd: (_) {
                                            if (controller.controlMode != ControlModeV13.ir) {
                                              controller.sendKey(
                                                RemoteKeyCodeV4.power,
                                                direction: RemoteDirectionV4.endLong,
                                              );
                                            }
                                          },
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

                                  const SizedBox(height: 12),

                                  // UPPER-MIDDLE ZONE: 3x2 Dark Glassmorphism App Cards (2 swipeable pages = 12 apps)
                                  AppShortcutsGridV16(
                                    shortcuts: controller.shortcuts,
                                    activePackage: controller.currentAppPackage,
                                    onLaunch: controller.launchApp,
                                    onSwap: controller.swapShortcuts,
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),

                              // LOWER THUMB ZONE: Theme-Adaptive Volume Bar -> Touchpad -> Bottom 5-Button Dock
                              Builder(
                                builder: (context) {
                                  final preset = controller.themePreset;
                                  final useCapsuleVolume =
                                      preset == AppThemePresetV23.graphite ||
                                      preset == AppThemePresetV23.cinema;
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

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      if (useCapsuleVolume)
                                        Container(
                                          key: const Key('vol_ios_capsule_v25'),
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: tokens.glassFill,
                                            borderRadius: BorderRadius.circular(
                                              preset == AppThemePresetV23.cinema ? 20 : 28,
                                            ),
                                            border: Border.all(
                                              color: _isDraggingVol
                                                  ? tokens.cyanGlow.withValues(alpha: 0.70)
                                                  : tokens.glassBorder,
                                              width: 0.9,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              _VolCircleButtonV20(
                                                key: const Key('btn_vol_down_v12'),
                                                icon: Icons.remove_rounded,
                                                label: 'ลดเสียง',
                                                onStep: () => _sendOneVolStep(false),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: GestureDetector(
                                                  key: const Key('vol_swipe_area_v20'),
                                                  behavior: HitTestBehavior.opaque,
                                                  dragStartBehavior: DragStartBehavior.down,
                                                  onHorizontalDragStart: (_) => _onVolDragStart(),
                                                  onHorizontalDragUpdate: (details) =>
                                                      _onVolDragUpdate(details.delta.dx),
                                                  onHorizontalDragEnd: (_) => _onVolDragEnd(),
                                                  onHorizontalDragCancel: _onVolDragEnd,
                                                  child: ClipRRect(
                                                    borderRadius: BorderRadius.circular(
                                                      preset == AppThemePresetV23.cinema ? 14 : 22,
                                                    ),
                                                    child: Container(
                                                      height: 44,
                                                      decoration: BoxDecoration(
                                                        color: tokens.isLight
                                                            ? const Color(0xFFC9D6E8)
                                                            : Colors.black.withValues(alpha: 0.34),
                                                        borderRadius: BorderRadius.circular(
                                                          preset == AppThemePresetV23.cinema ? 14 : 22,
                                                        ),
                                                        border: Border.all(
                                                          color: tokens.isLight
                                                              ? Colors.white
                                                              : Colors.white.withValues(alpha: 0.16),
                                                          width: 0.75,
                                                        ),
                                                      ),
                                                      child: Stack(
                                                        alignment: Alignment.centerLeft,
                                                        children: [
                                                          AnimatedFractionallySizedBox(
                                                            duration: const Duration(milliseconds: 85),
                                                            curve: Curves.easeOut,
                                                            widthFactor: displayVolFraction,
                                                            heightFactor: 1.0,
                                                            child: Container(
                                                              decoration: BoxDecoration(
                                                                gradient: tokens.accentGradient,
                                                              ),
                                                            ),
                                                          ),
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(horizontal: 12),
                                                            child: Row(
                                                              children: [
                                                                Icon(
                                                                  controller.volumeMuted
                                                                      ? Icons.volume_off_rounded
                                                                      : Icons.volume_up_rounded,
                                                                  size: 17,
                                                                  color: Colors.white,
                                                                ),
                                                                const SizedBox(width: 6),
                                                                Expanded(
                                                                  child: Text(
                                                                    displayVolLabel,
                                                                    maxLines: 1,
                                                                    overflow: TextOverflow.ellipsis,
                                                                    style: const TextStyle(
                                                                      color: Colors.white,
                                                                      fontSize: 13,
                                                                      fontWeight: FontWeight.w700,
                                                                      shadows: [
                                                                        Shadow(
                                                                          color: Color(0x66000000),
                                                                          blurRadius: 4,
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                                const SizedBox(width: 4),
                                                                InkWell(
                                                                  key: const Key('btn_mute_v12'),
                                                                  borderRadius: BorderRadius.circular(12),
                                                                  onTap: () {
                                                                    HapticFeedback.lightImpact();
                                                                    controller.sendKey(RemoteKeyCodeV4.volumeMute);
                                                                  },
                                                                  child: Container(
                                                                    padding: const EdgeInsets.symmetric(
                                                                      horizontal: 9,
                                                                      vertical: 4,
                                                                    ),
                                                                    decoration: BoxDecoration(
                                                                      color: Colors.black.withValues(alpha: 0.38),
                                                                      borderRadius: BorderRadius.circular(12),
                                                                      border: Border.all(
                                                                        color: Colors.white.withValues(alpha: 0.22),
                                                                        width: 0.7,
                                                                      ),
                                                                    ),
                                                                    child: Text(
                                                                      controller.volumeMuted ? 'เปิดเสียง' : 'ปิดเสียง',
                                                                      style: const TextStyle(
                                                                        color: Colors.white,
                                                                        fontSize: 11.5,
                                                                        fontWeight: FontWeight.w700,
                                                                      ),
                                                                    ),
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
                                              ),
                                              const SizedBox(width: 8),
                                              _VolCircleButtonV20(
                                                key: const Key('btn_vol_up_v12'),
                                                icon: Icons.add_rounded,
                                                label: 'เพิ่มเสียง',
                                                onStep: () => _sendOneVolStep(true),
                                              ),
                                            ],
                                          ),
                                        )
                                      else
                                        Container(
                                          key: const Key('vol_classic_bar_v25'),
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: preset == AppThemePresetV23.amoled
                                                ? const Color(0xFF000000)
                                                : tokens.glassFill,
                                            borderRadius: BorderRadius.circular(24),
                                            border: Border.all(
                                              color: _isDraggingVol
                                                  ? tokens.cyanGlow.withValues(alpha: 0.65)
                                                  : tokens.glassBorder,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              _VolCircleButtonV20(
                                                key: const Key('btn_vol_down_v12'),
                                                icon: Icons.remove_rounded,
                                                label: 'ลดเสียง',
                                                onStep: () => _sendOneVolStep(false),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: LayoutBuilder(
                                                  builder: (context, volBox) {
                                                    final trackWidth = volBox.maxWidth;
                                                    return GestureDetector(
                                                      key: const Key('vol_swipe_area_v20'),
                                                      behavior: HitTestBehavior.opaque,
                                                      dragStartBehavior: DragStartBehavior.down,
                                                      onHorizontalDragStart: (_) => _onVolDragStart(),
                                                      onHorizontalDragUpdate: (details) =>
                                                          _onVolDragUpdate(details.delta.dx),
                                                      onHorizontalDragEnd: (_) => _onVolDragEnd(),
                                                      onHorizontalDragCancel: _onVolDragEnd,
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                                        children: [
                                                          Row(
                                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                            children: [
                                                              Expanded(
                                                                child: Row(
                                                                  children: [
                                                                    Icon(
                                                                      controller.volumeMuted
                                                                          ? Icons.volume_off_rounded
                                                                          : Icons.volume_up_rounded,
                                                                      size: 16,
                                                                      color: _isDraggingVol
                                                                          ? tokens.cyanGlow
                                                                          : tokens.mutedText,
                                                                    ),
                                                                    const SizedBox(width: 6),
                                                                    Flexible(
                                                                      child: Text(
                                                                        displayVolLabel,
                                                                        maxLines: 1,
                                                                        overflow: TextOverflow.ellipsis,
                                                                        style: Theme.of(context)
                                                                            .textTheme
                                                                            .labelMedium
                                                                            ?.copyWith(fontWeight: FontWeight.w600),
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                              const SizedBox(width: 4),
                                                              InkWell(
                                                                key: const Key('btn_mute_v12'),
                                                                borderRadius: BorderRadius.circular(8),
                                                                onTap: () {
                                                                  HapticFeedback.lightImpact();
                                                                  controller.sendKey(RemoteKeyCodeV4.volumeMute);
                                                                },
                                                                child: Padding(
                                                                  padding: const EdgeInsets.symmetric(
                                                                    horizontal: 6,
                                                                    vertical: 4,
                                                                  ),
                                                                  child: Text(
                                                                    controller.volumeMuted ? 'เปิดเสียง' : 'ปิดเสียง',
                                                                    style: Theme.of(context)
                                                                        .textTheme
                                                                        .labelMedium
                                                                        ?.copyWith(
                                                                          color: tokens.cyanGlow,
                                                                          fontWeight: FontWeight.w700,
                                                                        ),
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          const SizedBox(height: 6),
                                                          SizedBox(
                                                            height: 16,
                                                            child: Stack(
                                                              alignment: Alignment.centerLeft,
                                                              clipBehavior: Clip.none,
                                                              children: [
                                                                ClipRRect(
                                                                  borderRadius: BorderRadius.circular(6),
                                                                  child: Container(
                                                                    height: preset == AppThemePresetV23.amoled ? 6 : 8,
                                                                    width: double.infinity,
                                                                    color: tokens.controlFill,
                                                                    alignment: Alignment.centerLeft,
                                                                    child: AnimatedFractionallySizedBox(
                                                                      duration: const Duration(milliseconds: 85),
                                                                      curve: Curves.easeOut,
                                                                      widthFactor: displayVolFraction,
                                                                      child: Container(
                                                                        decoration: BoxDecoration(
                                                                          gradient: tokens.accentGradient,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                                AnimatedPositioned(
                                                                  duration: const Duration(milliseconds: 85),
                                                                  curve: Curves.easeOut,
                                                                  left: (displayVolFraction * trackWidth - 7)
                                                                      .clamp(0.0, (trackWidth - 14).clamp(0.0, trackWidth)),
                                                                  child: AnimatedContainer(
                                                                    duration: const Duration(milliseconds: 80),
                                                                    width: _isDraggingVol ? 16 : 12,
                                                                    height: _isDraggingVol ? 16 : 12,
                                                                    decoration: BoxDecoration(
                                                                      shape: BoxShape.circle,
                                                                      color: Colors.white,
                                                                      boxShadow: [
                                                                        BoxShadow(
                                                                          color: tokens.cyanGlow.withValues(
                                                                            alpha: _isDraggingVol ? 0.85 : 0.45,
                                                                          ),
                                                                          blurRadius: _isDraggingVol ? 10 : 5,
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              _VolCircleButtonV20(
                                                key: const Key('btn_vol_up_v12'),
                                                icon: Icons.add_rounded,
                                                label: 'เพิ่มเสียง',
                                                onStep: () => _sendOneVolStep(true),
                                              ),
                                            ],
                                          ),
                                        ),

                                      const SizedBox(height: 14),

                                      // Theme-Adaptive Touchpad
                                      TouchpadControlV20(
                                        themePreset: preset,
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

                                      SizedBox(height: useFloatingDock ? 14 : 16),

                                      if (useFloatingDock)
                                        Container(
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
                                      else
                                        dockRow,
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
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
                boxShadow: highlighted
                    ? [
                        BoxShadow(
                          color: (activeAlert ? const Color(0xFFFF3B6B) : tokens.cyanGlow)
                              .withValues(alpha: activeAlert ? 0.50 : 0.30),
                          blurRadius: activeAlert ? 22 : 18,
                        ),
                      ]
                    : null,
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

class _VolCircleButtonV20 extends StatefulWidget {
  const _VolCircleButtonV20({
    super.key,
    required this.icon,
    required this.label,
    required this.onStep,
  });

  final IconData icon;
  final String label;
  final VoidCallback onStep;

  @override
  State<_VolCircleButtonV20> createState() => _VolCircleButtonV20State();
}

class _VolCircleButtonV20State extends State<_VolCircleButtonV20> {
  Timer? _repeatTimer;
  bool _isHolding = false;

  void _startHold() {
    _stopHold();
    setState(() => _isHolding = true);
    HapticFeedback.mediumImpact();
    widget.onStep();
    _repeatTimer = Timer.periodic(const Duration(milliseconds: 140), (_) {
      HapticFeedback.selectionClick();
      widget.onStep();
    });
  }

  void _stopHold() {
    _repeatTimer?.cancel();
    _repeatTimer = null;
    if (_isHolding && mounted) {
      setState(() => _isHolding = false);
    }
  }

  @override
  void dispose() {
    _repeatTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onLongPressStart: (_) => _startHold(),
        onLongPressEnd: (_) => _stopHold(),
        onLongPressCancel: _stopHold,
        child: AnimatedScale(
          scale: _isHolding ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 90),
          child: Material(
            color: _isHolding
                ? tokens.cyanGlow.withValues(alpha: 0.22)
                : tokens.controlFill,
            shape: CircleBorder(
              side: BorderSide(
                color: _isHolding ? tokens.cyanGlow : tokens.glassBorder,
                width: _isHolding ? 1.5 : 1.0,
              ),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                HapticFeedback.lightImpact();
                widget.onStep();
              },
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(widget.icon, size: 22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
