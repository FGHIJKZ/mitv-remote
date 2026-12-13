import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/ir_patterns.dart';
import '../../protocol/remote_codec_v4.dart';
import '../../theme/app_theme_v2.dart';

class TouchpadControlV20 extends StatefulWidget {
  const TouchpadControlV20({
    super.key,
    required this.onKeyTap,
    required this.onKeyHoldStart,
    required this.onKeyHoldEnd,
    this.themePreset = AppThemePresetV23.midnight,
    this.initialHoldDelay = const Duration(milliseconds: 280),
    this.repeatInterval = const Duration(milliseconds: 240),
    this.singleTapConfirmDelay = const Duration(milliseconds: 220),
    this.rapidBackWindow = const Duration(milliseconds: 280),
  });

  final void Function(int keyCode, IrAction irAction) onKeyTap;
  final void Function(int keyCode) onKeyHoldStart;
  final void Function(int keyCode) onKeyHoldEnd;
  final AppThemePresetV23 themePreset;
  final Duration initialHoldDelay;
  final Duration repeatInterval;
  final Duration singleTapConfirmDelay;
  final Duration rapidBackWindow;

  @override
  State<TouchpadControlV20> createState() => _TouchpadControlV20State();
}

class _TouchpadControlV20State extends State<TouchpadControlV20> {
  static const double _stepThreshold = 30.0;

  double _accX = 0;
  double _accY = 0;
  IconData? _flashIcon;
  Timer? _initialDelayTimer;
  Timer? _holdTimer;
  Timer? _flashClearTimer;
  Timer? _singleTapTimer;
  Timer? _rapidBackTimer;
  bool _rapidBackActive = false;
  bool _isHoldingOk = false;
  int? _heldKeyCode;
  IrAction? _heldIrAction;

  void _triggerSingle(int keyCode, IrAction irAction, IconData icon) {
    HapticFeedback.selectionClick();
    widget.onKeyTap(keyCode, irAction);
    _flashClearTimer?.cancel();
    setState(() => _flashIcon = icon);
    _flashClearTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted && _heldKeyCode == null && !_isHoldingOk) {
        setState(() => _flashIcon = null);
      }
    });
  }

  void _cancelTapTimers() {
    _singleTapTimer?.cancel();
    _singleTapTimer = null;
    _rapidBackTimer?.cancel();
    _rapidBackTimer = null;
    _rapidBackActive = false;
  }

  void _handleTap() {
    // Already in rapid-tap Back mode -> every subsequent tap fires Back immediately.
    if (_rapidBackActive) {
      _rapidBackTimer?.cancel();
      _rapidBackTimer = Timer(widget.rapidBackWindow, () {
        _rapidBackActive = false;
      });
      HapticFeedback.mediumImpact();
      _triggerSingle(RemoteKeyCodeV4.back, IrAction.back, Icons.undo_rounded);
      return;
    }

    // Second tap within confirm window -> cancel pending OK and fire Back immediately.
    if (_singleTapTimer != null && _singleTapTimer!.isActive) {
      _singleTapTimer!.cancel();
      _singleTapTimer = null;
      _rapidBackActive = true;
      _rapidBackTimer?.cancel();
      _rapidBackTimer = Timer(widget.rapidBackWindow, () {
        _rapidBackActive = false;
      });
      HapticFeedback.mediumImpact();
      _triggerSingle(RemoteKeyCodeV4.back, IrAction.back, Icons.undo_rounded);
      return;
    }

    // First tap -> wait briefly to distinguish single OK vs start of rapid-tap Back.
    _singleTapTimer = Timer(widget.singleTapConfirmDelay, () {
      _singleTapTimer = null;
      if (!mounted || _isHoldingOk) return;
      _triggerSingle(
        RemoteKeyCodeV4.dpadCenter,
        IrAction.ok,
        Icons.check_circle_outline_rounded,
      );
    });
  }

  void _startOkLongPress() {
    _cancelTapTimers();
    _stopDragHold();
    if (_isHoldingOk) return;
    _isHoldingOk = true;
    HapticFeedback.mediumImpact();
    _flashClearTimer?.cancel();
    setState(() => _flashIcon = Icons.radio_button_checked_rounded);
    widget.onKeyHoldStart(RemoteKeyCodeV4.dpadCenter);
  }

  void _endOkLongPress() {
    if (!_isHoldingOk) return;
    _isHoldingOk = false;
    widget.onKeyHoldEnd(RemoteKeyCodeV4.dpadCenter);
    if (mounted && _flashIcon != null) {
      setState(() => _flashIcon = null);
    }
  }

  void _activateDragDirection(int keyCode, IrAction irAction, IconData icon) {
    if (_heldKeyCode == keyCode &&
        (_initialDelayTimer?.isActive == true || _holdTimer?.isActive == true)) {
      return;
    }

    _cancelTapTimers();
    _initialDelayTimer?.cancel();
    _holdTimer?.cancel();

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
    if (mounted && !_isHoldingOk && _flashIcon != null) {
      setState(() => _flashIcon = null);
    }
  }

  void _onPanStart(DragStartDetails _) {
    _cancelTapTimers();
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
    if (_isHoldingOk) {
      _isHoldingOk = false;
      widget.onKeyHoldEnd(RemoteKeyCodeV4.dpadCenter);
    }
    _initialDelayTimer?.cancel();
    _holdTimer?.cancel();
    _flashClearTimer?.cancel();
    _singleTapTimer?.cancel();
    _rapidBackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    final preset = widget.themePreset;

    final double outerRadius = switch (preset) {
      AppThemePresetV23.midnight => 32,
      AppThemePresetV23.graphite => 34,
      AppThemePresetV23.amoled => 16,
      AppThemePresetV23.cinema => 20,
    };

    final BoxDecoration outerDeco = switch (preset) {
      AppThemePresetV23.midnight => BoxDecoration(
          borderRadius: BorderRadius.circular(outerRadius),
          gradient: tokens.accentGradient,
          boxShadow: [
            BoxShadow(
              color: tokens.cyanGlow.withValues(alpha: _isHoldingOk ? 0.36 : 0.22),
              blurRadius: _isHoldingOk ? 28 : 24,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: tokens.purpleGlow.withValues(alpha: 0.20),
              blurRadius: 30,
            ),
          ],
        ),
      AppThemePresetV23.graphite => BoxDecoration(
          borderRadius: BorderRadius.circular(outerRadius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.16),
              tokens.controlFill.withValues(alpha: 0.80),
              tokens.bgBottom.withValues(alpha: 0.92),
            ],
            stops: const [0.0, 0.42, 1.0],
          ),
          border: Border.all(
            color: _isHoldingOk ? tokens.cyanGlow : Colors.white.withValues(alpha: 0.28),
            width: _isHoldingOk ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.32),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
      AppThemePresetV23.amoled => BoxDecoration(
          borderRadius: BorderRadius.circular(outerRadius),
          color: const Color(0xFF000000),
          border: Border.all(
            color: _isHoldingOk
                ? tokens.cyanGlow
                : tokens.cyanGlow.withValues(alpha: 0.55),
            width: _isHoldingOk ? 1.8 : 1.1,
          ),
        ),
      AppThemePresetV23.cinema => BoxDecoration(
          borderRadius: BorderRadius.circular(outerRadius),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF421520),
              Color(0xFF1A070B),
            ],
          ),
          border: Border.all(
            color: tokens.cyanGlow.withValues(alpha: _isHoldingOk ? 0.95 : 0.60),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: tokens.cyanGlow.withValues(alpha: 0.22),
              blurRadius: 22,
            ),
          ],
        ),
    };

    final BoxDecoration innerDeco = switch (preset) {
      AppThemePresetV23.midnight => BoxDecoration(
          gradient: const RadialGradient(
            colors: [Color(0xFF211D3F), Color(0xFF131126)],
            radius: 0.95,
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1),
        ),
      AppThemePresetV23.graphite => BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.55),
            radius: 1.05,
            colors: [
              tokens.cyanGlow.withValues(alpha: 0.08),
              Colors.transparent,
            ],
          ),
        ),
      AppThemePresetV23.amoled => const BoxDecoration(color: Color(0xFF000000)),
      AppThemePresetV23.cinema => BoxDecoration(
          gradient: RadialGradient(
            colors: [
              tokens.cyanGlow.withValues(alpha: 0.14),
              Colors.transparent,
            ],
            radius: 0.95,
          ),
        ),
    };

    return Semantics(
      label: 'ทัชแพดควบคุมทิศทาง ปัดหรือลากค้างเพื่อเลื่อน แตะตกลง แตะค้างตกลงค้าง แตะรัวๆ เพื่อย้อนกลับ',
      child: Container(
        key: const Key('touchpad_surface_v20'),
        width: double.infinity,
        height: 236,
        padding: preset == AppThemePresetV23.midnight ? const EdgeInsets.all(2) : EdgeInsets.zero,
        decoration: outerDeco,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(
            preset == AppThemePresetV23.midnight ? outerRadius - 2 : outerRadius - 1,
          ),
          clipBehavior: Clip.antiAlias,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTap: _handleTap,
            onLongPressStart: (_) => _startOkLongPress(),
            onLongPressEnd: (_) => _endOkLongPress(),
            onLongPressCancel: _endOkLongPress,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: (_) => _stopDragHold(),
            onPanCancel: _stopDragHold,
            child: Ink(
              decoration: innerDeco,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (preset == AppThemePresetV23.amoled) ...[
                    Positioned.fill(
                      child: Center(
                        child: Container(
                          height: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 42),
                          color: tokens.cyanGlow.withValues(alpha: 0.16),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Center(
                        child: Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(vertical: 42),
                          color: tokens.cyanGlow.withValues(alpha: 0.16),
                        ),
                      ),
                    ),
                  ],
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
                        : Padding(
                            key: const ValueKey('idle'),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.touch_app_rounded,
                                  size: 28,
                                  color: tokens.primaryText.withValues(alpha: 0.72),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'ปัดหรือลากค้างเลื่อน • แตะตกลง • กดค้างตกลงค้าง',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: tokens.mutedText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'แตะรัวๆ เพื่อย้อนกลับ',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: tokens.mutedText.withValues(alpha: 0.75),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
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
