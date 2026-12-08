import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec.dart';
import '../../theme/app_theme.dart';

class DpadControl extends StatelessWidget {
  const DpadControl({
    super.key,
    required this.onKeyTap,
    required this.onKeyHoldStart,
    required this.onKeyHoldEnd,
  });

  final void Function(int keyCode, IrAction irAction) onKeyTap;
  final void Function(int keyCode) onKeyHoldStart;
  final void Function(int keyCode) onKeyHoldEnd;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 204,
      height: 204,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tokens.surfaceElevated,
        border: Border.all(color: tokens.controlBorder, width: 1.5),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 6,
            child: _DirectionButton(
              key: const Key('btn_up'),
              icon: Icons.keyboard_arrow_up_rounded,
              label: 'ขึ้น',
              onTap: () => onKeyTap(RemoteKeyCode.dpadUp, IrAction.dpadUp),
              onHoldStart: () => onKeyHoldStart(RemoteKeyCode.dpadUp),
              onHoldEnd: () => onKeyHoldEnd(RemoteKeyCode.dpadUp),
            ),
          ),
          Positioned(
            bottom: 6,
            child: _DirectionButton(
              key: const Key('btn_down'),
              icon: Icons.keyboard_arrow_down_rounded,
              label: 'ลง',
              onTap: () => onKeyTap(RemoteKeyCode.dpadDown, IrAction.dpadDown),
              onHoldStart: () => onKeyHoldStart(RemoteKeyCode.dpadDown),
              onHoldEnd: () => onKeyHoldEnd(RemoteKeyCode.dpadDown),
            ),
          ),
          Positioned(
            left: 6,
            child: _DirectionButton(
              key: const Key('btn_left'),
              icon: Icons.keyboard_arrow_left_rounded,
              label: 'ซ้าย',
              onTap: () => onKeyTap(RemoteKeyCode.dpadLeft, IrAction.dpadLeft),
              onHoldStart: () => onKeyHoldStart(RemoteKeyCode.dpadLeft),
              onHoldEnd: () => onKeyHoldEnd(RemoteKeyCode.dpadLeft),
            ),
          ),
          Positioned(
            right: 6,
            child: _DirectionButton(
              key: const Key('btn_right'),
              icon: Icons.keyboard_arrow_right_rounded,
              label: 'ขวา',
              onTap: () => onKeyTap(RemoteKeyCode.dpadRight, IrAction.dpadRight),
              onHoldStart: () => onKeyHoldStart(RemoteKeyCode.dpadRight),
              onHoldEnd: () => onKeyHoldEnd(RemoteKeyCode.dpadRight),
            ),
          ),
          Semantics(
            button: true,
            label: 'ตกลง OK',
            child: Material(
              color: tokens.controlSurface,
              shape: CircleBorder(
                side: BorderSide(color: tokens.accent.withValues(alpha: 0.55), width: 1.5),
              ),
              child: InkWell(
                key: const Key('btn_ok'),
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.mediumImpact();
                  onKeyTap(RemoteKeyCode.dpadCenter, IrAction.ok);
                },
                child: SizedBox(
                  width: 70,
                  height: 70,
                  child: Center(
                    child: Text(
                      'OK',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DirectionButton extends StatelessWidget {
  const _DirectionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    required this.onHoldStart,
    required this.onHoldEnd,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          onLongPress: () {
            HapticFeedback.mediumImpact();
            onHoldStart();
          },
          onTapUp: (_) => onHoldEnd(),
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(icon, size: 30, color: colorScheme.onSurface),
          ),
        ),
      ),
    );
  }
}
