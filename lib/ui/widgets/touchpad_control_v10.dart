import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec_v4.dart';
import '../../theme/app_theme_v2.dart';

class TouchpadControlV10 extends StatefulWidget {
  const TouchpadControlV10({
    super.key,
    required this.onKeyTap,
  });

  final void Function(int keyCode, IrAction irAction) onKeyTap;

  @override
  State<TouchpadControlV10> createState() => _TouchpadControlV10State();
}

class _TouchpadControlV10State extends State<TouchpadControlV10> {
  static const double _stepThreshold = 34.0;

  double _accX = 0;
  double _accY = 0;
  IconData? _flashIcon;

  void _trigger(int keyCode, IrAction irAction, IconData icon) {
    HapticFeedback.selectionClick();
    widget.onKeyTap(keyCode, irAction);
    setState(() => _flashIcon = icon);
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (mounted && _flashIcon == icon) {
        setState(() => _flashIcon = null);
      }
    });
  }

  void _onPanStart(DragStartDetails _) {
    _accX = 0;
    _accY = 0;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _accX += details.delta.dx;
    _accY += details.delta.dy;

    if (_accX.abs() >= _stepThreshold && _accX.abs() >= _accY.abs()) {
      if (_accX > 0) {
        _trigger(RemoteKeyCodeV4.dpadRight, IrAction.dpadRight, Icons.keyboard_arrow_right_rounded);
      } else {
        _trigger(RemoteKeyCodeV4.dpadLeft, IrAction.dpadLeft, Icons.keyboard_arrow_left_rounded);
      }
      _accX = 0;
      _accY = 0;
    } else if (_accY.abs() >= _stepThreshold && _accY.abs() > _accX.abs()) {
      if (_accY > 0) {
        _trigger(RemoteKeyCodeV4.dpadDown, IrAction.dpadDown, Icons.keyboard_arrow_down_rounded);
      } else {
        _trigger(RemoteKeyCodeV4.dpadUp, IrAction.dpadUp, Icons.keyboard_arrow_up_rounded);
      }
      _accX = 0;
      _accY = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;

    return Semantics(
      label: 'ทัชแพดควบคุมทิศทาง ปัดเพื่อเลื่อน แตะเพื่อตกลง กดค้างเพื่อย้อนกลับ',
      child: Container(
        key: const Key('touchpad_surface_v10'),
        width: 224,
        height: 224,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: tokens.accentGradient,
          boxShadow: [
            BoxShadow(
              color: tokens.cyanGlow.withValues(alpha: 0.22),
              blurRadius: 24,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: tokens.purpleGlow.withValues(alpha: 0.20),
              blurRadius: 30,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          clipBehavior: Clip.antiAlias,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _trigger(RemoteKeyCodeV4.dpadCenter, IrAction.ok, Icons.check_circle_outline_rounded),
            onLongPress: () {
              HapticFeedback.mediumImpact();
              _trigger(RemoteKeyCodeV4.back, IrAction.back, Icons.undo_rounded);
            },
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            child: Ink(
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  colors: [
                    Color(0xFF211D3F),
                    Color(0xFF131126),
                  ],
                  radius: 0.92,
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
                    top: 12,
                    child: Icon(Icons.keyboard_arrow_up_rounded, size: 18, color: tokens.mutedText.withValues(alpha: 0.45)),
                  ),
                  Positioned(
                    bottom: 12,
                    child: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: tokens.mutedText.withValues(alpha: 0.45)),
                  ),
                  Positioned(
                    left: 12,
                    child: Icon(Icons.keyboard_arrow_left_rounded, size: 18, color: tokens.mutedText.withValues(alpha: 0.45)),
                  ),
                  Positioned(
                    right: 12,
                    child: Icon(Icons.keyboard_arrow_right_rounded, size: 18, color: tokens.mutedText.withValues(alpha: 0.45)),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 120),
                    child: _flashIcon != null
                        ? Icon(
                            _flashIcon,
                            key: ValueKey(_flashIcon),
                            size: 46,
                            color: tokens.cyanGlow,
                          )
                        : Column(
                            key: const ValueKey('idle'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.touch_app_rounded, size: 28, color: Colors.white.withValues(alpha: 0.72)),
                              const SizedBox(height: 6),
                              Text(
                                'ปัดเพื่อเลื่อน • แตะตกลง',
                                style: TextStyle(
                                  color: tokens.mutedText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'กดค้างเพื่อย้อนกลับ',
                                style: TextStyle(
                                  color: tokens.mutedText.withValues(alpha: 0.72),
                                  fontSize: 11,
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
    );
  }
}
