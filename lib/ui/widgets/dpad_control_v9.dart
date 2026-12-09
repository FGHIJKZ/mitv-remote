import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec_v4.dart';
import '../../theme/app_theme_v2.dart';

class DpadControlV9 extends StatelessWidget {
  const DpadControlV9({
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
      width: 224,
      height: 224,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: tokens.accentGradient,
        boxShadow: [
          BoxShadow(
            color: tokens.cyanGlow.withValues(alpha: 0.24),
            blurRadius: 28,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: tokens.purpleGlow.withValues(alpha: 0.22),
            blurRadius: 34,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [
              Color(0xFF1E1B3A),
              Color(0xFF121024),
            ],
            radius: 0.88,
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 8,
              child: _DirButtonV9(
                key: const Key('btn_dpad_up_v9'),
                icon: Icons.keyboard_arrow_up_rounded,
                label: 'ขึ้น',
                onTap: () => onKeyTap(RemoteKeyCodeV4.dpadUp, IrAction.dpadUp),
                onHoldStart: () => onKeyHoldStart(RemoteKeyCodeV4.dpadUp),
                onHoldEnd: () => onKeyHoldEnd(RemoteKeyCodeV4.dpadUp),
              ),
            ),
            Positioned(
              bottom: 8,
              child: _DirButtonV9(
                key: const Key('btn_dpad_down_v9'),
                icon: Icons.keyboard_arrow_down_rounded,
                label: 'ลง',
                onTap: () => onKeyTap(RemoteKeyCodeV4.dpadDown, IrAction.dpadDown),
                onHoldStart: () => onKeyHoldStart(RemoteKeyCodeV4.dpadDown),
                onHoldEnd: () => onKeyHoldEnd(RemoteKeyCodeV4.dpadDown),
              ),
            ),
            Positioned(
              left: 8,
              child: _DirButtonV9(
                key: const Key('btn_dpad_left_v9'),
                icon: Icons.keyboard_arrow_left_rounded,
                label: 'ซ้าย',
                onTap: () => onKeyTap(RemoteKeyCodeV4.dpadLeft, IrAction.dpadLeft),
                onHoldStart: () => onKeyHoldStart(RemoteKeyCodeV4.dpadLeft),
                onHoldEnd: () => onKeyHoldEnd(RemoteKeyCodeV4.dpadLeft),
              ),
            ),
            Positioned(
              right: 8,
              child: _DirButtonV9(
                key: const Key('btn_dpad_right_v9'),
                icon: Icons.keyboard_arrow_right_rounded,
                label: 'ขวา',
                onTap: () => onKeyTap(RemoteKeyCodeV4.dpadRight, IrAction.dpadRight),
                onHoldStart: () => onKeyHoldStart(RemoteKeyCodeV4.dpadRight),
                onHoldEnd: () => onKeyHoldEnd(RemoteKeyCodeV4.dpadRight),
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
                    key: const Key('btn_ok_v9'),
                    customBorder: const CircleBorder(),
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      onKeyTap(RemoteKeyCodeV4.dpadCenter, IrAction.ok);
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

class _DirButtonV9 extends StatefulWidget {
  const _DirButtonV9({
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
  State<_DirButtonV9> createState() => _DirButtonV9State();
}

class _DirButtonV9State extends State<_DirButtonV9> {
  bool _isHolding = false;

  void _startHold() {
    if (_isHolding) return;
    setState(() => _isHolding = true);
    HapticFeedback.mediumImpact();
    widget.onHoldStart();
  }

  void _endHold() {
    if (!_isHolding) return;
    if (mounted) {
      setState(() => _isHolding = false);
    } else {
      _isHolding = false;
    }
    widget.onHoldEnd();
  }

  @override
  void dispose() {
    if (_isHolding) {
      _isHolding = false;
      widget.onHoldEnd();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPressStart: (_) => _startHold(),
        onLongPressEnd: (_) => _endHold(),
        onLongPressCancel: _endHold,
        child: AnimatedScale(
          scale: _isHolding ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 80),
          child: Material(
            color: _isHolding
                ? tokens.cyanGlow.withValues(alpha: 0.22)
                : Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                HapticFeedback.lightImpact();
                widget.onTap();
              },
              child: SizedBox(
                width: 56,
                height: 56,
                child: Icon(
                  widget.icon,
                  size: 30,
                  color: _isHolding ? tokens.cyanGlow : colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
