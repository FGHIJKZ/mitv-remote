import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../protocol/ir_patterns.dart';
import '../protocol/remote_codec.dart';
import '../state/remote_controller.dart';
import '../theme/app_theme.dart';
import 'widgets/app_shortcuts_row.dart';
import 'widgets/discovery_pairing_sheet.dart';
import 'widgets/dpad_control.dart';
import 'widgets/utility_sheets.dart';

class RemoteScreen extends StatelessWidget {
  const RemoteScreen({super.key, required this.controller});

  final RemoteController controller;

  void _openDiscoverySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DiscoveryPairingSheet(controller: controller),
    );
  }

  void _openKeyboardSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => KeyboardInputSheet(onSendText: controller.sendText),
    );
  }

  void _openNumberPadSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => NumberPadSheet(
        onDigitKey: (code) => controller.sendKey(code),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final tvLabel = controller.activeTv?.displayName ?? 'แตะเพื่อเลือกทีวี';
        final dotColor = switch (controller.status) {
          ConnectionStatus.connected => tokens.connectedGreen,
          ConnectionStatus.connecting ||
          ConnectionStatus.pairing ||
          ConnectionStatus.scanning =>
            tokens.warningAmber,
          ConnectionStatus.disconnected => tokens.mutedText,
        };

        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Bar: TV selector + Wi-Fi/IR mode + Power
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              button: true,
                              label: 'เลือกหรือค้นหาทีวี',
                              child: Material(
                                color: tokens.surfaceElevated,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(color: tokens.controlBorder),
                                ),
                                child: InkWell(
                                  key: const Key('btn_tv_selector'),
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => _openDiscoverySheet(context),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(minHeight: 48),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 10,
                                            height: 10,
                                            decoration: BoxDecoration(
                                              color: dotColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              tvLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                          Icon(Icons.expand_more_rounded, color: tokens.mutedText),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _ModePill(
                            mode: controller.controlMode,
                            onModeChanged: controller.setControlMode,
                          ),
                          const SizedBox(width: 8),
                          Semantics(
                            button: true,
                            label: 'เปิด/ปิดทีวี Power',
                            child: Material(
                              color: tokens.powerRed.withValues(alpha: 0.16),
                              shape: CircleBorder(side: BorderSide(color: tokens.powerRed)),
                              child: InkWell(
                                key: const Key('btn_power'),
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  HapticFeedback.heavyImpact();
                                  controller.sendKey(
                                    RemoteKeyCode.power,
                                    irFallback: IrAction.power,
                                  );
                                },
                                onLongPress: controller.hasIr
                                    ? () {
                                        HapticFeedback.heavyImpact();
                                        controller.sendIr(IrAction.power);
                                      }
                                    : null,
                                child: SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Icon(
                                    Icons.power_settings_new_rounded,
                                    color: tokens.powerRed,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (controller.errorMessage != null) ...[
                        const SizedBox(height: 10),
                        Material(
                          color: tokens.powerRed.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline_rounded, size: 18, color: tokens.powerRed),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    controller.errorMessage!,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'ปิดแจ้งเตือน',
                                  onPressed: controller.clearError,
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // 4 Main App Shortcut Buttons
                      AppShortcutsRow(
                        shortcuts: controller.shortcuts,
                        onLaunch: controller.launchApp,
                        onCustomize: (index, current) {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => AppShortcutPickerSheet(
                              slotIndex: index,
                              current: current,
                              onSelected: (picked) => controller.updateShortcut(index, picked),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 16),

                      // Navigation Core: D-Pad + Back/Home/Menu/Source
                      Center(
                        child: DpadControl(
                          onKeyTap: (keyCode, irAction) =>
                              controller.sendKey(keyCode, irFallback: irAction),
                          onKeyHoldStart: (keyCode) => controller.sendKey(
                            keyCode,
                            direction: RemoteDirection.startLong,
                          ),
                          onKeyHoldEnd: (keyCode) => controller.sendKey(
                            keyCode,
                            direction: RemoteDirection.endLong,
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Expanded(
                            child: _ActionButton(
                              key: const Key('btn_back'),
                              icon: Icons.arrow_back_rounded,
                              label: 'ย้อนกลับ',
                              onTap: () => controller.sendKey(
                                RemoteKeyCode.back,
                                irFallback: IrAction.back,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionButton(
                              key: const Key('btn_home'),
                              icon: Icons.home_rounded,
                              label: 'หน้าหลัก',
                              onTap: () => controller.sendKey(
                                RemoteKeyCode.home,
                                irFallback: IrAction.home,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionButton(
                              key: const Key('btn_menu'),
                              icon: Icons.tune_rounded,
                              label: 'เมนู',
                              onTap: () => controller.sendKey(
                                RemoteKeyCode.settings,
                                irFallback: IrAction.menu,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionButton(
                              key: const Key('btn_input'),
                              icon: Icons.input_rounded,
                              label: 'สัญญาณ',
                              onTap: () => controller.sendKey(RemoteKeyCode.tvInput),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Volume + Mute + Channel Rockers
                      Row(
                        children: [
                          Expanded(
                            child: _RockerPill(
                              title: 'เสียง${controller.volumeLevel != null ? ' (${controller.volumeLevel})' : ''}',
                              upKey: const Key('btn_vol_up'),
                              downKey: const Key('btn_vol_down'),
                              upIcon: Icons.volume_up_rounded,
                              downIcon: Icons.volume_down_rounded,
                              onUp: () => controller.sendKey(
                                RemoteKeyCode.volumeUp,
                                irFallback: IrAction.volumeUp,
                              ),
                              onDown: () => controller.sendKey(
                                RemoteKeyCode.volumeDown,
                                irFallback: IrAction.volumeDown,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            children: [
                              _CircleAction(
                                key: const Key('btn_mute'),
                                icon: controller.volumeMuted
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_mute_rounded,
                                label: 'ปิดเสียง',
                                active: controller.volumeMuted,
                                onTap: () => controller.sendKey(RemoteKeyCode.volumeMute),
                              ),
                              const SizedBox(height: 10),
                              _CircleAction(
                                key: const Key('btn_play_pause'),
                                icon: Icons.play_arrow_rounded,
                                label: 'เล่น/หยุด',
                                onTap: () => controller.sendKey(RemoteKeyCode.mediaPlayPause),
                              ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _RockerPill(
                              title: 'ช่อง',
                              upKey: const Key('btn_ch_up'),
                              downKey: const Key('btn_ch_down'),
                              upIcon: Icons.keyboard_arrow_up_rounded,
                              downIcon: Icons.keyboard_arrow_down_rounded,
                              onUp: () => controller.sendKey(RemoteKeyCode.channelUp),
                              onDown: () => controller.sendKey(RemoteKeyCode.channelDown),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Media Seek + Utilities
                      Row(
                        children: [
                          Expanded(
                            child: _ActionButton(
                              key: const Key('btn_rewind'),
                              icon: Icons.fast_rewind_rounded,
                              label: 'ย้อน',
                              onTap: () => controller.sendKey(RemoteKeyCode.mediaRewind),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionButton(
                              key: const Key('btn_keyboard'),
                              icon: Icons.keyboard_rounded,
                              label: 'คีย์บอร์ด',
                              onTap: () => _openKeyboardSheet(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionButton(
                              key: const Key('btn_numpad'),
                              icon: Icons.dialpad_rounded,
                              label: 'ตัวเลข',
                              onTap: () => _openNumberPadSheet(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionButton(
                              key: const Key('btn_forward'),
                              icon: Icons.fast_forward_rounded,
                              label: 'กรอไป',
                              onTap: () => controller.sendKey(RemoteKeyCode.mediaFastForward),
                            ),
                          ),
                        ],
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

class _ModePill extends StatelessWidget {
  const _ModePill({required this.mode, required this.onModeChanged});

  final ControlMode mode;
  final ValueChanged<ControlMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.controlBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeOption(
            label: 'Wi-Fi',
            selected: mode == ControlMode.wifi,
            onTap: () => onModeChanged(ControlMode.wifi),
          ),
          _ModeOption(
            label: 'IR',
            selected: mode == ControlMode.ir,
            onTap: () => onModeChanged(ControlMode.ir),
          ),
        ],
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;
    return Material(
      color: selected ? tokens.accent.withValues(alpha: 0.22) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected ? tokens.accent : tokens.mutedText,
                ),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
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
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: tokens.controlSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: tokens.controlBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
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

class _RockerPill extends StatelessWidget {
  const _RockerPill({
    required this.title,
    required this.upKey,
    required this.downKey,
    required this.upIcon,
    required this.downIcon,
    required this.onUp,
    required this.onDown,
  });

  final String title;
  final Key upKey;
  final Key downKey;
  final IconData upIcon;
  final IconData downIcon;
  final VoidCallback onUp;
  final VoidCallback onDown;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;
    return Container(
      decoration: BoxDecoration(
        color: tokens.controlSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.controlBorder),
      ),
      child: Column(
        children: [
          InkWell(
            key: upKey,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            onTap: () {
              HapticFeedback.lightImpact();
              onUp();
            },
            child: SizedBox(
              height: 48,
              width: double.infinity,
              child: Icon(upIcon, size: 26),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              title,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: tokens.mutedText,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          InkWell(
            key: downKey,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
            onTap: () {
              HapticFeedback.lightImpact();
              onDown();
            },
            child: SizedBox(
              height: 48,
              width: double.infinity,
              child: Icon(downIcon, size: 26),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: active ? tokens.accent.withValues(alpha: 0.22) : tokens.controlSurface,
        shape: CircleBorder(
          side: BorderSide(color: active ? tokens.accent : tokens.controlBorder),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: SizedBox(
            width: 54,
            height: 54,
            child: Icon(icon, size: 24, color: active ? tokens.accent : null),
          ),
        ),
      ),
    );
  }
}
