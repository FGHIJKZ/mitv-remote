import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec_v4.dart';
import '../../theme/app_theme_v2.dart';

class TouchpadControlV14 extends StatefulWidget {
  const TouchpadControlV14({
    super.key,
    required this.onKeyTap,
    this.initialHoldDelay = const Duration(milliseconds: 280),
    this.repeatInterval = const Duration(milliseconds: 240),
    this.doubleTapWindow = const Duration(milliseconds: 220),
  });

  final void Function(int keyCode, IrAction irAction) onKeyTap;
  final Duration initialHoldDelay;
  final Duration repeatInterval;
  final Duration doubleTapWindow;

  @override
  State<TouchpadControlV14> createState() => _TouchpadControlV14State();
}

class _TouchpadControlV14State extends State<TouchpadControlV14> {
  static const double _stepThreshold = 30.0;

  double _accX = 0;
  double _accY = 0;
  IconData? _flashIcon;
  Timer? _initialDelayTimer;
  Timer? _holdTimer;
  Timer? _flashClearTimer;
  Timer? _singleTapTimer;
  int? _heldKeyCode;
  IrAction? _heldIrAction;

  void _triggerSingle(int keyCode, IrAction irAction, IconData icon) {
    HapticFeedback.selectionClick();
    widget.onKeyTap(keyCode, irAction);
    _flashClearTimer?.cancel();
    setState(() => _flashIcon = icon);
    _flashClearTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted && _heldKeyCode == null) {
        setState(() => _flashIcon = null);
      }
    });
  }

  void _handleTap() {
    if (_singleTapTimer != null && _singleTapTimer!.isActive) {
      // Second tap within window -> Back (cancels pending OK tap).
      _singleTapTimer!.cancel();
      _singleTapTimer = null;
      HapticFeedback.mediumImpact();
      _triggerSingle(
        RemoteKeyCodeV4.back,
        IrAction.back,
        Icons.undo_rounded,
      );
      return;
    }

    _singleTapTimer = Timer(widget.doubleTapWindow, () {
      _singleTapTimer = null;
      if (!mounted) return;
      _triggerSingle(
        RemoteKeyCodeV4.dpadCenter,
        IrAction.ok,
        Icons.check_circle_outline_rounded,
      );
    });
  }

  void _activateDragDirection(int keyCode, IrAction irAction, IconData icon) {
    // Already holding in this direction: let the steady timer drive scrolling
    // instead of double-firing on every pan update.
    if (_heldKeyCode == keyCode &&
        (_initialDelayTimer?.isActive == true || _holdTimer?.isActive == true)) {
      return;
    }

    _initialDelayTimer?.cancel();
    _holdTimer?.cancel();
    _singleTapTimer?.cancel();
    _singleTapTimer = null;

    _heldKeyCode = keyCode;
    _heldIrAction = irAction;

    HapticFeedback.selectionClick();
    widget.onKeyTap(keyCode, irAction);
    _flashClearTimer?.cancel();
    if (_flashIcon != icon) {
      setState(() => _flashIcon = icon);
    }

    _initialDelayTimer = Timer(widget.initialHoldDelay, () {
      if (!mounted || _heldKeyCode != keyCode) return;
      _holdTimer = Timer.periodic(widget.repeatInterval, (_) {
        if (!mounted || _heldKeyCode == null || _heldIrAction == null) return;
        HapticFeedback.selectionClick();
        widget.onKeyTap(_heldKeyCode!, _heldIrAction!);
      });
    });
  }

  void _stopDragHold() {
    _initialDelayTimer?.cancel();
    _initialDelayTimer = null;
    _holdTimer?.cancel();
    _holdTimer = null;
    _heldKeyCode = null;
    _heldIrAction = null;
    _accX = 0;
    _accY = 0;
    if (mounted && _flashIcon != null) {
      setState(() => _flashIcon = null);
    }
  }

  void _onPanStart(DragStartDetails _) {
    _singleTapTimer?.cancel();
    _singleTapTimer = null;
    _stopDragHold();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _accX += details.delta.dx;
    _accY += details.delta.dy;

    if (_accX.abs() >= _stepThreshold && _accX.abs() >= _accY.abs()) {
      if (_accX > 0) {
        _activateDragDirection(
          RemoteKeyCodeV4.dpadRight,
          IrAction.dpadRight,
          Icons.keyboard_arrow_right_rounded,
        );
      } else {
        _activateDragDirection(
          RemoteKeyCodeV4.dpadLeft,
          IrAction.dpadLeft,
          Icons.keyboard_arrow_left_rounded,
        );
      }
      _accX = 0;
      _accY = 0;
    } else if (_accY.abs() >= _stepThreshold && _accY.abs() > _accX.abs()) {
      if (_accY > 0) {
        _activateDragDirection(
          RemoteKeyCodeV4.dpadDown,
          IrAction.dpadDown,
          Icons.keyboard_arrow_down_rounded,
        );
      } else {
        _activateDragDirection(
          RemoteKeyCodeV4.dpadUp,
          IrAction.dpadUp,
          Icons.keyboard_arrow_up_rounded,
        );
      }
      _accX = 0;
      _accY = 0;
    }
  }

  @override
  void dispose() {
    _initialDelayTimer?.cancel();
    _holdTimer?.cancel();
    _flashClearTimer?.cancel();
    _singleTapTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;

    return Semantics(
      label: 'ทัชแพดควบคุมทิศทาง ลากค้างเพื่อเลื่อนต่อเนื่อง แตะเพื่อตกลง แตะ 2 ครั้งเพื่อย้อนกลับ',
      child: Container(
        key: const Key('touchpad_surface_v14'),
        width: double.infinity,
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
            dragStartBehavior: DragStartBehavior.down,
            onTap: _handleTap,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: (_) => _stopDragHold(),
            onPanCancel: _stopDragHold,
            child: Ink(
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  colors: [
                    Color(0xFF211D3F),
                    Color(0xFF131126),
                  ],
                  radius: 0.95,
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
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 18,
                      color: tokens.mutedText.withValues(alpha: 0.45),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: tokens.mutedText.withValues(alpha: 0.45),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    child: Icon(
                      Icons.keyboard_arrow_left_rounded,
                      size: 18,
                      color: tokens.mutedText.withValues(alpha: 0.45),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    child: Icon(
                      Icons.keyboard_arrow_right_rounded,
                      size: 18,
                      color: tokens.mutedText.withValues(alpha: 0.45),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 120),
                    child: _flashIcon != null
                        ? Icon(
                            _flashIcon,
                            key: ValueKey(_flashIcon),
                            size: 48,
                            color: tokens.cyanGlow,
                          )
                        : Column(
                            key: const ValueKey('idle'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.touch_app_rounded, size: 28, color: Colors.white.withValues(alpha: 0.72)),
                              const SizedBox(height: 6),
                              Text(
                                'ปัดหรือลากค้างเพื่อเลื่อน • แตะตกลง',
                                style: TextStyle(
                                  color: tokens.mutedText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'แตะ 2 ครั้งเพื่อย้อนกลับ',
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
