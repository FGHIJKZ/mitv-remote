import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut_v2.dart';
import '../../protocol/remote_codec_v2.dart';
import '../../state/remote_controller_v2.dart';
import '../../theme/app_theme_v2.dart';

class KeyboardInputSheetV2 extends StatefulWidget {
  const KeyboardInputSheetV2({
    super.key,
    required this.onSendText,
    required this.onBackspace,
    required this.onEnter,
  });

  final Future<void> Function(String text) onSendText;
  final Future<void> Function() onBackspace;
  final Future<void> Function() onEnter;

  @override
  State<KeyboardInputSheetV2> createState() => _KeyboardInputSheetV2State();
}

class _KeyboardInputSheetV2State extends State<KeyboardInputSheetV2> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    HapticFeedback.mediumImpact();
    final text = _ctrl.text;
    if (text.isEmpty) return;
    await widget.onSendText(text);
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'แป้นพิมพ์ทีวี (ไทย / อังกฤษ)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                key: const Key('btn_close_keyboard_v2'),
                tooltip: 'ปิด',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            autofocus: true,
            textInputAction: TextInputAction.send,
            decoration: const InputDecoration(
              hintText: 'พิมพ์ข้อความ…',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _send(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _send,
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('ส่งไปทีวี'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    widget.onBackspace();
                  },
                  icon: const Icon(Icons.backspace_outlined, size: 18),
                  label: const Text('ลบ'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.purpleGlow.withValues(alpha: 0.24),
                  ),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    widget.onEnter();
                  },
                  icon: const Icon(Icons.keyboard_return_rounded, size: 18),
                  label: const Text('Enter'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class QuickToolsSheetV2 extends StatelessWidget {
  const QuickToolsSheetV2({super.key, required this.controller});

  final RemoteControllerV2 controller;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    const digits = [1, 2, 3, 4, 5, 6, 7, 8, 9, -1, 0, -2];

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'เครื่องมือเพิ่มเติม',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('โหมด Wi-Fi'),
                        selected: controller.controlMode == ControlModeV2.wifi,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          controller.setControlMode(ControlModeV2.wifi);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('โหมดอินฟราเรด (IR)'),
                        selected: controller.controlMode == ControlModeV2.ir,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          controller.setControlMode(ControlModeV2.ir);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          controller.sendKey(RemoteKeyCodeV2.channelUp);
                        },
                        icon: const Icon(Icons.keyboard_arrow_up_rounded),
                        label: const Text('ช่อง +'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          controller.sendKey(RemoteKeyCodeV2.channelDown);
                        },
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        label: const Text('ช่อง -'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          controller.sendKey(RemoteKeyCodeV2.tvInput);
                        },
                        icon: const Icon(Icons.input_rounded),
                        label: const Text('สัญญาณ'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'แป้นตัวเลข',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: tokens.mutedText),
                ),
                const SizedBox(height: 8),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.3,
                  children: digits.map((d) {
                    if (d == -1) {
                      return _NumBtnV2(
                        label: 'ลบ',
                        color: tokens.controlFill,
                        onTap: () => controller.sendBackspace(),
                      );
                    }
                    if (d == -2) {
                      return _NumBtnV2(
                        label: 'ตกลง',
                        color: tokens.cyanGlow.withValues(alpha: 0.25),
                        onTap: () => controller.sendKey(RemoteKeyCodeV2.dpadCenter),
                      );
                    }
                    return _NumBtnV2(
                      label: '$d',
                      color: tokens.controlFill,
                      onTap: () => controller.sendKey(RemoteKeyCodeV2.digitKeyCode(d)!),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NumBtnV2 extends StatelessWidget {
  const _NumBtnV2({required this.label, required this.color, required this.onTap});

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Center(
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class AppShortcutPickerSheetV2 extends StatefulWidget {
  const AppShortcutPickerSheetV2({
    super.key,
    required this.slotIndex,
    required this.current,
    required this.onSelected,
  });

  final int slotIndex;
  final AppShortcutV2 current;
  final ValueChanged<AppShortcutV2> onSelected;

  @override
  State<AppShortcutPickerSheetV2> createState() => _AppShortcutPickerSheetV2State();
}

class _AppShortcutPickerSheetV2State extends State<AppShortcutPickerSheetV2> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _urlCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'เลือกแอปสำหรับช่องที่ ${widget.slotIndex + 1}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppShortcutV2.presets.map((preset) {
                return ChoiceChip(
                  label: Text(preset.label),
                  selected: preset.id == widget.current.id,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    widget.onSelected(preset);
                    Navigator.of(context).pop();
                  },
                );
              }).toList(),
            ),
            const Divider(height: 24),
            Text('หรือใส่ลิงก์เว็บแอปเอง', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'ชื่อปุ่ม',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _urlCtrl,
              decoration: const InputDecoration(
                labelText: 'ลิงก์ (เช่น https://www.youtube.com)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () {
                HapticFeedback.mediumImpact();
                final name = _nameCtrl.text.trim();
                final url = _urlCtrl.text.trim();
                if (name.isEmpty || url.isEmpty) return;
                widget.onSelected(
                  AppShortcutV2(
                    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                    label: name,
                    packageName: '',
                    launchStrategy: AppLaunchStrategy.appLink,
                    appLink: url,
                  ),
                );
                Navigator.of(context).pop();
              },
              child: const Text('บันทึก'),
            ),
          ],
        ),
      ),
    );
  }
}
