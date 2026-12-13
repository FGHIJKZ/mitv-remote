import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/youtube_link_parser_v14.dart';
import '../../theme/app_theme_v2.dart';

class KeyboardInputSheetV2 extends StatefulWidget {
  const KeyboardInputSheetV2({
    super.key,
    required this.onSendText,
    required this.onBackspace,
    required this.onEnter,
    this.onPasteYoutube,
  });

  final Future<void> Function(String text) onSendText;
  final Future<void> Function() onBackspace;
  final Future<void> Function() onEnter;
  final Future<bool> Function(String rawText)? onPasteYoutube;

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

  Future<void> _pasteAndSend() async {
    HapticFeedback.mediumImpact();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) return;
    if (widget.onPasteYoutube != null &&
        YoutubeLinkParserV14.extractNormalizedUrl(text) != null) {
      await widget.onPasteYoutube!(text);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await widget.onSendText(text);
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
                flex: 3,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: _send,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('ส่งไปทีวี'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    widget.onBackspace();
                  },
                  icon: const Icon(Icons.backspace_outlined, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('ลบ'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    backgroundColor: tokens.purpleGlow.withValues(alpha: 0.24),
                  ),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    widget.onEnter();
                  },
                  icon: const Icon(Icons.keyboard_return_rounded, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Enter'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('btn_paste_and_send_v11'),
            onPressed: _pasteAndSend,
            icon: const Icon(Icons.content_paste_go_rounded, size: 18),
            label: const Text('วางและส่งจากคลิปบอร์ด (รองรับลิงก์ YouTube)'),
          ),
        ],
      ),
    );
  }
}
