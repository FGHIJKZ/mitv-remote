import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec_v2.dart';
import '../../theme/app_theme_v2.dart';

class DpadControlV2 extends StatelessWidget {
  const DpadControlV2({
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
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 220,
      height: 220,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.cyanGlow.withValues(alpha: 0.75),
            tokens.purpleGlow.withValues(alpha: 0.75),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.purpleGlow.withValues(alpha: 0.16),
            blurRadius: 28,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              Color(0xFF1A1E33),
              Color(0xFF101322),
            ],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 6,
              child: _DirButtonV2(
                key: const Key('btn_up_v2'),
                icon: Icons.keyboard_arrow_up_rounded,
                label: 'ขึ้น',
                onTap: () => onKeyTap(RemoteKeyCodeV2.dpadUp, IrAction.dpadUp),
                onHoldStart: () => onKeyHoldStart(RemoteKeyCodeV2.dpadUp),
                onHoldEnd: () => onKeyHoldEnd(RemoteKeyCodeV2.dpadUp),
              ),
            ),
            Positioned(
              bottom: 6,
              child: _DirButtonV2(
                key: const Key('btn_down_v2'),
                icon: Icons.keyboard_arrow_down_rounded,
                label: 'ลง',
                onTap: () => onKeyTap(RemoteKeyCodeV2.dpadDown, IrAction.dpadDown),
                onHoldStart: () => onKeyHoldStart(RemoteKeyCodeV2.dpadDown),
                onHoldEnd: () => onKeyHoldEnd(RemoteKeyCodeV2.dpadDown),
              ),
            ),
            Positioned(
              left: 6,
              child: _DirButtonV2(
                key: const Key('btn_left_v2'),
                icon: Icons.keyboard_arrow_left_rounded,
                label: 'ซ้าย',
                onTap: () => onKeyTap(RemoteKeyCodeV2.dpadLeft, IrAction.dpadLeft),
                onHoldStart: () => onKeyHoldStart(RemoteKeyCodeV2.dpadLeft),
                onHoldEnd: () => onKeyHoldEnd(RemoteKeyCodeV2.dpadLeft),
              ),
            ),
            Positioned(
              right: 6,
              child: _DirButtonV2(
                key: const Key('btn_right_v2'),
                icon: Icons.keyboard_arrow_right_rounded,
                label: 'ขวา',
                onTap: () => onKeyTap(RemoteKeyCodeV2.dpadRight, IrAction.dpadRight),
                onHoldStart: () => onKeyHoldStart(RemoteKeyCodeV2.dpadRight),
                onHoldEnd: () => onKeyHoldEnd(RemoteKeyCodeV2.dpadRight),
              ),
            ),
            Semantics(
              button: true,
              label: 'ตกลง',
              child: Container(
                width: 88,
                height: 88,
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: tokens.accentGradient,
                  boxShadow: [
                    BoxShadow(
                      color: tokens.cyanGlow.withValues(alpha: 0.22),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Material(
                  color: const Color(0xFF0E101D),
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: const Key('btn_ok_v2'),
                    customBorder: const CircleBorder(),
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      onKeyTap(RemoteKeyCodeV2.dpadCenter, IrAction.ok);
                    },
                    child: Center(
                      child: Text(
                        'ตกลง',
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
      ),
    );
  }
}

class _DirButtonV2 extends StatelessWidget {
  const _DirButtonV2({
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
            width: 54,
            height: 54,
            child: Icon(icon, size: 30, color: colorScheme.onSurface),
          ),
        ),
      ),
    );
  }
}
