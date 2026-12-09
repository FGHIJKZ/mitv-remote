import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../protocol/ir_patterns.dart';
import '../protocol/remote_codec_v4.dart';
import '../state/remote_controller_v11.dart';
import '../theme/app_theme_v2.dart';
import 'widgets/app_shortcuts_grid_v9.dart';
import 'widgets/discovery_pairing_sheet_v11.dart';
import 'widgets/dpad_control_v9.dart';
import 'widgets/touchpad_control_v10.dart';
import 'widgets/update_dialog_v11.dart';
import 'widgets/utility_sheets_v2.dart';
import 'widgets/utility_sheets_v11.dart';

class RemoteScreenV11 extends StatefulWidget {
  const RemoteScreenV11({super.key, required this.controller});

  final RemoteControllerV11 controller;

  @override
  State<RemoteScreenV11> createState() => _RemoteScreenV11State();
}

class _RemoteScreenV11State extends State<RemoteScreenV11> {
  bool _updateDialogOpen = false;
  int? _shownUpdateVersionCode;

  RemoteControllerV11 get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    controller.addListener(_maybeShowUpdateDialog);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowUpdateDialog());
  }

  @override
  void didUpdateWidget(covariant RemoteScreenV11 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_maybeShowUpdateDialog);
      widget.controller.addListener(_maybeShowUpdateDialog);
    }
  }

  @override
  void dispose() {
    controller.removeListener(_maybeShowUpdateDialog);
    super.dispose();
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
        builder: (dialogContext) => UpdateDialogV11(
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
      builder: (_) => DiscoveryPairingSheetV11(controller: controller),
    );
  }

  void _openKeyboardSheet(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => KeyboardInputSheetV2(
        onSendText: controller.sendText,
        onBackspace: controller.sendBackspace,
        onEnter: controller.sendEnter,
      ),
    );
  }

  void _openQuickTools(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => QuickToolsSheetV11(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final statusDotColor = switch (controller.status) {
          ConnectionStatusV11.connected =>
            controller.isTvOn ? tokens.onlineGreen : tokens.warningAmber,
          ConnectionStatusV11.connecting ||
          ConnectionStatusV11.scanning ||
          ConnectionStatusV11.pairing =>
            tokens.warningAmber,
          ConnectionStatusV11.offline => tokens.mutedText,
        };

        final headerHeadline = controller.status == ConnectionStatusV11.connected && controller.isTvOn
            ? 'กำลังเปิด ${controller.currentAppTitle}'
            : controller.activeTv == null
                ? 'แตะสถานะเพื่อจับคู่'
                : controller.activeTv!.displayName;

        final volLevel = controller.volumeLevel ?? 0;
        final volMax = (controller.volumeMax == null || controller.volumeMax == 0)
            ? 100
            : controller.volumeMax!;
        final volFraction = (volLevel / volMax).clamp(0.0, 1.0);
        final bannerMsg = controller.errorMessage ?? controller.thaiStatusNotice;

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  tokens.bgTop,
                  const Color(0xFF131126),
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
                                            key: const Key('btn_tv_selector_v11'),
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
                                      _CompactTopCircleV11(
                                        key: const Key('btn_settings_v11'),
                                        icon: Icons.settings_outlined,
                                        label: 'ตั้งค่าทีวี',
                                        onTap: controller.openTvSettings,
                                      ),
                                      const SizedBox(width: 6),
                                      _CompactTopCircleV11(
                                        key: const Key('btn_more_tools_v11'),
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
                                            if (controller.controlMode == ControlModeV11.ir &&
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
                                            if (controller.controlMode != ControlModeV11.ir) {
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
                                              key: const Key('btn_power_v11'),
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
                                      key: const Key('banner_sleep_timer_v11'),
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
                                            key: const Key('btn_cancel_sleep_banner_v11'),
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

                                  // UPPER-MIDDLE ZONE: 2x2 Main 4 App Shortcut Cards
                                  AppShortcutsGridV9(
                                    shortcuts: controller.shortcuts,
                                    activePackage: controller.currentAppPackage,
                                    onLaunch: controller.launchApp,
                                    onCustomize: (index, current) {
                                      showModalBottomSheet<void>(
                                        context: context,
                                        isScrollControlled: true,
                                        builder: (_) => AppShortcutPickerSheetV11(
                                          slotIndex: index,
                                          current: current,
                                          onSelected: (picked) => controller.updateShortcut(index, picked),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),

                              // LOWER THUMB ZONE: Volume Bar -> Hero D-Pad -> Bottom 5-Button Dock
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Horizontal Volume Bar Card
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: tokens.glassFill,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(color: tokens.glassBorder),
                                    ),
                                    child: Row(
                                      children: [
                                        _VolCircleButtonV11(
                                          key: const Key('btn_vol_down_v11'),
                                          icon: Icons.remove_rounded,
                                          label: 'ลดเสียง',
                                          onStep: () => controller.sendKey(
                                            RemoteKeyCodeV4.volumeDown,
                                            irFallback: IrAction.volumeDown,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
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
                                                          color: tokens.mutedText,
                                                        ),
                                                        const SizedBox(width: 6),
                                                        Flexible(
                                                          child: Text(
                                                            controller.volumeLevel != null
                                                                ? 'เสียง $volLevel'
                                                                : 'ระดับเสียง',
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
                                                    key: const Key('btn_mute_v11'),
                                                    borderRadius: BorderRadius.circular(8),
                                                    onTap: () {
                                                      HapticFeedback.lightImpact();
                                                      controller.sendKey(RemoteKeyCodeV4.volumeMute);
                                                    },
                                                    child: Padding(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                                      child: Text(
                                                        controller.volumeMuted ? 'เปิดเสียง' : 'ปิดเสียง',
                                                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                                              color: tokens.cyanGlow,
                                                              fontWeight: FontWeight.w700,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              ClipRRect(
                                                borderRadius: BorderRadius.circular(6),
                                                child: Container(
                                                  height: 6,
                                                  color: tokens.controlFill,
                                                  alignment: Alignment.centerLeft,
                                                  child: FractionallySizedBox(
                                                    widthFactor: controller.volumeLevel != null ? volFraction : 0.5,
                                                    child: Container(
                                                      decoration: BoxDecoration(gradient: tokens.accentGradient),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        _VolCircleButtonV11(
                                          key: const Key('btn_vol_up_v11'),
                                          icon: Icons.add_rounded,
                                          label: 'เพิ่มเสียง',
                                          onStep: () => controller.sendKey(
                                            RemoteKeyCodeV4.volumeUp,
                                            irFallback: IrAction.volumeUp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  // Compact D-Pad | Touchpad mode toggle
                                  Center(
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        color: tokens.glassFill,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: tokens.glassBorder),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _ModePillV11(
                                            key: const Key('btn_mode_dpad_v11'),
                                            icon: Icons.gamepad_rounded,
                                            label: 'D-Pad',
                                            selected: !controller.useTouchpad,
                                            onTap: () => controller.setUseTouchpad(false),
                                          ),
                                          _ModePillV11(
                                            key: const Key('btn_mode_touchpad_v11'),
                                            icon: Icons.touch_app_rounded,
                                            label: 'ทัชแพด',
                                            selected: controller.useTouchpad,
                                            onTap: () => controller.setUseTouchpad(true),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  // Rewind << | Hero D-Pad / Touchpad | Fast-Forward >>
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        _VolCircleButtonV11(
                                          key: const Key('btn_rewind_v11'),
                                          icon: Icons.fast_rewind_rounded,
                                          label: 'กรอถอยหลัง',
                                          onStep: () => controller.sendKey(RemoteKeyCodeV4.mediaRewind),
                                        ),
                                        const SizedBox(width: 8),
                                        AnimatedSwitcher(
                                          duration: const Duration(milliseconds: 180),
                                          child: controller.useTouchpad
                                              ? TouchpadControlV10(
                                                  key: const ValueKey('touchpad'),
                                                  onKeyTap: (keyCode, irAction) =>
                                                      controller.sendKey(keyCode, irFallback: irAction),
                                                )
                                              : DpadControlV9(
                                                  key: const ValueKey('dpad'),
                                                  onKeyTap: (keyCode, irAction) =>
                                                      controller.sendKey(keyCode, irFallback: irAction),
                                                  onKeyHoldStart: (keyCode) => controller.sendKey(
                                                    keyCode,
                                                    direction: RemoteDirectionV4.startLong,
                                                  ),
                                                  onKeyHoldEnd: (keyCode) => controller.sendKey(
                                                    keyCode,
                                                    direction: RemoteDirectionV4.endLong,
                                                  ),
                                                ),
                                        ),
                                        const SizedBox(width: 8),
                                        _VolCircleButtonV11(
                                          key: const Key('btn_fast_forward_v11'),
                                          icon: Icons.fast_forward_rounded,
                                          label: 'กรอเดินหน้า',
                                          onStep: () => controller.sendKey(RemoteKeyCodeV4.mediaFastForward),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 14),

                                  // Bottom 5-Button Action Dock (easiest one-handed reach)
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      _RoundActionV11(
                                        key: const Key('btn_back_v11'),
                                        icon: Icons.undo_rounded,
                                        label: 'ย้อนกลับ',
                                        onTap: () => controller.sendKey(
                                          RemoteKeyCodeV4.back,
                                          irFallback: IrAction.back,
                                        ),
                                      ),
                                      _RoundActionV11(
                                        key: const Key('btn_home_v11'),
                                        icon: Icons.home_rounded,
                                        label: 'หน้าหลัก',
                                        onTap: () => controller.sendKey(
                                          RemoteKeyCodeV4.home,
                                          irFallback: IrAction.home,
                                        ),
                                      ),
                                      _RoundActionV11(
                                        key: const Key('btn_voice_v11'),
                                        icon: controller.isVoiceListening
                                            ? Icons.graphic_eq_rounded
                                            : Icons.mic_rounded,
                                        label: controller.isVoiceListening ? 'กำลังฟัง...' : 'สั่งด้วยเสียง',
                                        highlighted: true,
                                        activeAlert: controller.isVoiceListening,
                                        onTap: () => controller.toggleVoiceSearch(),
                                      ),
                                      _RoundActionV11(
                                        key: const Key('btn_keyboard_v11'),
                                        icon: Icons.keyboard_alt_outlined,
                                        label: 'พิมพ์',
                                        onTap: () => _openKeyboardSheet(context),
                                      ),
                                      _RoundActionV11(
                                        key: const Key('btn_play_pause_v11'),
                                        icon: Icons.play_arrow_rounded,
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
                                        onTap: () => controller.sendKey(RemoteKeyCodeV4.mediaPlayPause),
                                      ),
                                    ],
                                  ),
                                ],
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

class _ModePillV11 extends StatelessWidget {
  const _ModePillV11({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: selected ? tokens.accentGradient : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? const Color(0xFF080A14) : tokens.mutedText,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? const Color(0xFF080A14) : tokens.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactTopCircleV11 extends StatelessWidget {
  const _CompactTopCircleV11({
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

class _RoundActionV11 extends StatelessWidget {
  const _RoundActionV11({
    super.key,
    required this.icon,
    this.iconWidget,
    required this.label,
    required this.onTap,
    this.highlighted = false,
    this.activeAlert = false,
  });

  final IconData icon;
  final Widget? iconWidget;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;
  final bool activeAlert;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final fgColor = activeAlert
        ? Colors.white
        : (highlighted ? const Color(0xFF080A14) : Colors.white);
    const activeGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFF4D6D), Color(0xFFFF1E56)],
    );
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
                shape: BoxShape.circle,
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
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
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

class _VolCircleButtonV11 extends StatefulWidget {
  const _VolCircleButtonV11({
    super.key,
    required this.icon,
    required this.label,
    required this.onStep,
  });

  final IconData icon;
  final String label;
  final VoidCallback onStep;

  @override
  State<_VolCircleButtonV11> createState() => _VolCircleButtonV11State();
}

class _VolCircleButtonV11State extends State<_VolCircleButtonV11> {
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
