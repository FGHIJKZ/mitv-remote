import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../protocol/ir_patterns.dart';
import '../protocol/remote_codec_v4.dart';
import '../state/remote_controller_v7.dart';
import '../theme/app_theme_v2.dart';
import 'widgets/app_shortcuts_grid_v7.dart';
import 'widgets/discovery_pairing_sheet_v7.dart';
import 'widgets/dpad_control_v2.dart';
import 'widgets/update_dialog_v7.dart';
import 'widgets/utility_sheets_v2.dart';
import 'widgets/utility_sheets_v7.dart';

class RemoteScreenV7 extends StatefulWidget {
  const RemoteScreenV7({super.key, required this.controller});

  final RemoteControllerV7 controller;

  @override
  State<RemoteScreenV7> createState() => _RemoteScreenV7State();
}

class _RemoteScreenV7State extends State<RemoteScreenV7> {
  bool _updateDialogOpen = false;
  int? _shownUpdateVersionCode;

  RemoteControllerV7 get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    controller.addListener(_maybeShowUpdateDialog);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowUpdateDialog());
  }

  @override
  void didUpdateWidget(covariant RemoteScreenV7 oldWidget) {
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
        builder: (dialogContext) => UpdateDialogV7(
          update: update,
          onDownload: () {
            controller.openUpdateDownload();
          },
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
      builder: (_) => DiscoveryPairingSheetV7(controller: controller),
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
      builder: (_) => QuickToolsSheetV7(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final statusDotColor = switch (controller.status) {
          ConnectionStatusV7.connected =>
            controller.isTvOn ? tokens.onlineGreen : tokens.warningAmber,
          ConnectionStatusV7.connecting ||
          ConnectionStatusV7.scanning ||
          ConnectionStatusV7.pairing =>
            tokens.warningAmber,
          ConnectionStatusV7.offline => tokens.mutedText,
        };

        final headerHeadline = controller.status == ConnectionStatusV7.connected && controller.isTvOn
            ? 'กำลังเปิด ${controller.currentAppTitle}'
            : controller.activeTv == null
                ? 'แตะสถานะเพื่อจับคู่'
                : controller.activeTv!.displayName;

        final powerTitle = controller.controlMode == ControlModeV7.ir
            ? 'โหมดอินฟราเรด (IR)'
            : controller.status == ConnectionStatusV7.connected
                ? (controller.isTvOn ? 'ทีวีเปิดอยู่' : 'ทีวีปิดอยู่')
                : 'ทีวียังไม่เชื่อมต่อ';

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
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header: รีโมททีวี / กำลังเปิด ... + สถานะ + เครื่องมือ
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
                                        .labelMedium
                                        ?.copyWith(color: tokens.mutedText),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    headerHeadline,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Semantics(
                              button: true,
                              label: 'สถานะการเชื่อมต่อทีวี ${controller.connectionBadgeThai}',
                              child: Material(
                                color: tokens.glassFill,
                                shape: StadiumBorder(side: BorderSide(color: tokens.glassBorder)),
                                child: InkWell(
                                  key: const Key('btn_tv_selector_v7'),
                                  customBorder: const StadiumBorder(),
                                  onTap: () => _openDiscoverySheet(context),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(minHeight: 40),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: statusDotColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            controller.connectionBadgeThai,
                                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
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
                            const SizedBox(width: 8),
                            Semantics(
                              button: true,
                              label: 'เครื่องมือเพิ่มเติม',
                              child: Material(
                                color: tokens.glassFill,
                                shape: CircleBorder(side: BorderSide(color: tokens.glassBorder)),
                                child: InkWell(
                                  key: const Key('btn_more_tools_v7'),
                                  customBorder: const CircleBorder(),
                                  onTap: () => _openQuickTools(context),
                                  child: const SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: Icon(Icons.tune_rounded, size: 20),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Power & TV Status Glass Card
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: tokens.glassFill,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: tokens.glassBorder),
                          ),
                          child: Row(
                            children: [
                              Semantics(
                                button: true,
                                label: 'เปิดหรือปิดทีวี',
                                child: GestureDetector(
                                  onLongPressStart: (_) {
                                    HapticFeedback.heavyImpact();
                                    if (controller.controlMode == ControlModeV7.ir && controller.hasIr) {
                                      controller.sendIr(IrAction.power);
                                    } else {
                                      controller.sendKey(
                                        RemoteKeyCodeV4.power,
                                        direction: RemoteDirectionV4.startLong,
                                      );
                                    }
                                  },
                                  onLongPressEnd: (_) {
                                    if (controller.controlMode != ControlModeV7.ir) {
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
                                      key: const Key('btn_power_v7'),
                                      customBorder: const CircleBorder(),
                                      onTap: () {
                                        HapticFeedback.heavyImpact();
                                        controller.sendKey(
                                          RemoteKeyCodeV4.power,
                                          irFallback: IrAction.power,
                                        );
                                      },
                                      child: SizedBox(
                                        width: 52,
                                        height: 52,
                                        child: Icon(
                                          Icons.power_settings_new_rounded,
                                          color: tokens.powerRed,
                                          size: 26,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      powerTitle,
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'แตะเปิด/ปิด • กดค้างเพื่อแสดงตัวเลือก',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: tokens.mutedText),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Semantics(
                                button: true,
                                label: 'ตั้งค่าทีวี',
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Material(
                                      color: tokens.controlFill,
                                      shape: CircleBorder(side: BorderSide(color: tokens.glassBorder)),
                                      child: InkWell(
                                        key: const Key('btn_settings_v7'),
                                        customBorder: const CircleBorder(),
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          controller.openTvSettings();
                                        },
                                        child: const SizedBox(
                                          width: 48,
                                          height: 48,
                                          child: Icon(Icons.settings_outlined, size: 22),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'ตั้งค่าทีวี',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(color: tokens.mutedText),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (bannerMsg != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: (controller.errorMessage != null
                                      ? tokens.powerRed
                                      : tokens.warningAmber)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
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
                                  size: 18,
                                  color: controller.errorMessage != null
                                      ? tokens.powerRed
                                      : tokens.warningAmber,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    bannerMsg,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                                if (controller.errorMessage != null)
                                  IconButton(
                                    tooltip: 'ปิดข้อความ',
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      controller.clearError();
                                    },
                                    icon: const Icon(Icons.close_rounded, size: 18),
                                  ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 14),

                        // Hero Glowing Cyan-Purple D-Pad
                        Center(
                          child: DpadControlV2(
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

                        const SizedBox(height: 14),

                        // 5-Button Circular Row (ย้อนกลับ / หน้าหลัก / สั่งด้วยเสียง / พิมพ์ / เล่น-หยุด)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _RoundActionV7(
                              key: const Key('btn_back_v7'),
                              icon: Icons.undo_rounded,
                              label: 'ย้อนกลับ',
                              onTap: () => controller.sendKey(
                                RemoteKeyCodeV4.back,
                                irFallback: IrAction.back,
                              ),
                            ),
                            _RoundActionV7(
                              key: const Key('btn_home_v7'),
                              icon: Icons.home_rounded,
                              label: 'หน้าหลัก',
                              onTap: () => controller.sendKey(
                                RemoteKeyCodeV4.home,
                                irFallback: IrAction.home,
                              ),
                            ),
                            _RoundActionV7(
                              key: const Key('btn_voice_v7'),
                              icon: controller.isVoiceListening
                                  ? Icons.graphic_eq_rounded
                                  : Icons.mic_rounded,
                              label: controller.isVoiceListening ? 'กำลังฟัง...' : 'สั่งด้วยเสียง',
                              highlighted: true,
                              activeAlert: controller.isVoiceListening,
                              onTap: () => controller.toggleVoiceSearch(),
                            ),
                            _RoundActionV7(
                              key: const Key('btn_keyboard_v7'),
                              icon: Icons.keyboard_alt_outlined,
                              label: 'พิมพ์',
                              onTap: () => _openKeyboardSheet(context),
                            ),
                            _RoundActionV7(
                              key: const Key('btn_play_pause_v7'),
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

                        const SizedBox(height: 14),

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
                              _VolCircleButtonV7(
                                key: const Key('btn_vol_down_v7'),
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
                                                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        InkWell(
                                          key: const Key('btn_mute_v7'),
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
                              _VolCircleButtonV7(
                                key: const Key('btn_vol_up_v7'),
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

                        const SizedBox(height: 16),

                        // 2x2 Glassmorphic App Cards
                        AppShortcutsGridV7(
                          shortcuts: controller.shortcuts,
                          activePackage: controller.currentAppPackage,
                          onLaunch: controller.launchApp,
                          onCustomize: (index, current) {
                            showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              builder: (_) => AppShortcutPickerSheetV7(
                                slotIndex: index,
                                current: current,
                                onSelected: (picked) => controller.updateShortcut(index, picked),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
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

class _RoundActionV7 extends StatelessWidget {
  const _RoundActionV7({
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
    final activeGradient = const LinearGradient(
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

class _VolCircleButtonV7 extends StatefulWidget {
  const _VolCircleButtonV7({
    super.key,
    required this.icon,
    required this.label,
    required this.onStep,
  });

  final IconData icon;
  final String label;
  final VoidCallback onStep;

  @override
  State<_VolCircleButtonV7> createState() => _VolCircleButtonV7State();
}

class _VolCircleButtonV7State extends State<_VolCircleButtonV7> {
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
