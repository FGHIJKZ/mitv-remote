import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_shortcut.dart';
import '../../protocol/remote_codec.dart';
import '../../theme/app_theme.dart';

class KeyboardInputSheet extends StatefulWidget {
  const KeyboardInputSheet({super.key, required this.onSendText});

  final Future<void> Function(String text) onSendText;

  @override
  State<KeyboardInputSheet> createState() => _KeyboardInputSheetState();
}

class _KeyboardInputSheetState extends State<KeyboardInputSheet> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _ctrl.text;
    if (text.trim().isEmpty) return;
    await widget.onSendText(text);
    if (mounted) Navigator.of(context).pop();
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ส่งข้อความไปยังทีวี',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'พิมพ์คำค้นหาหรือข้อความ',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.send_rounded),
            label: const Text('ส่งไปที่ทีวี'),
          ),
        ],
      ),
    );
  }
}

class NumberPadSheet extends StatelessWidget {
  const NumberPadSheet({super.key, required this.onDigitKey});

  final ValueChanged<int> onDigitKey;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;
    const digits = [1, 2, 3, 4, 5, 6, 7, 8, 9, -1, 0, -2];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'แป้นตัวเลข / ช่องทีวี',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.0,
            children: digits.map((d) {
              if (d == -1) {
                return _PadButton(
                  label: 'ลบ',
                  color: tokens.controlSurface,
                  onTap: () => onDigitKey(RemoteKeyCode.back),
                );
              }
              if (d == -2) {
                return _PadButton(
                  label: 'OK',
                  color: tokens.accent.withValues(alpha: 0.25),
                  onTap: () => onDigitKey(RemoteKeyCode.dpadCenter),
                );
              }
              return _PadButton(
                label: '$d',
                color: tokens.controlSurface,
                onTap: () => onDigitKey(RemoteKeyCode.digitKeyCode(d)!),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _PadButton extends StatelessWidget {
  const _PadButton({required this.label, required this.color, required this.onTap});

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

class AppShortcutPickerSheet extends StatefulWidget {
  const AppShortcutPickerSheet({
    super.key,
    required this.slotIndex,
    required this.current,
    required this.onSelected,
  });

  final int slotIndex;
  final AppShortcut current;
  final ValueChanged<AppShortcut> onSelected;

  @override
  State<AppShortcutPickerSheet> createState() => _AppShortcutPickerSheetState();
}

class _AppShortcutPickerSheetState extends State<AppShortcutPickerSheet> {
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
              'เลือกแอปสำหรับปุ่มลัดที่ ${widget.slotIndex + 1}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppShortcut.presets.map((preset) {
                final selected = preset.id == widget.current.id;
                return ChoiceChip(
                  label: Text(preset.label),
                  selected: selected,
                  onSelected: (_) {
                    widget.onSelected(preset);
                    Navigator.of(context).pop();
                  },
                );
              }).toList(),
            ),
            const Divider(height: 24),
            Text('หรือกำหนดลิงก์แอปเอง', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'ชื่อปุ่ม', border: OutlineInputBorder(), isDense: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _urlCtrl,
              decoration: const InputDecoration(
                labelText: 'App Link (เช่น https://www.twitch.tv)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () {
                final name = _nameCtrl.text.trim();
                final url = _urlCtrl.text.trim();
                if (name.isEmpty || url.isEmpty) return;
                widget.onSelected(
                  AppShortcut(
                    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                    label: name,
                    appLink: url,
                    iconKey: 'tv',
                    brandColorHex: 0xFF38BDF8,
                  ),
                );
                Navigator.of(context).pop();
              },
              child: const Text('บันทึกปุ่มลัด'),
            ),
          ],
        ),
      ),
    );
  }
}
