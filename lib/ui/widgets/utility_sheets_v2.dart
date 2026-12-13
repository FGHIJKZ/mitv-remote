import 'dart:ui';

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
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tokens.sheetTop.withValues(alpha: 0.90),
                tokens.sheetBottom.withValues(alpha: 0.95),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.24), width: 0.9),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                16 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.30),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'แป้นพิมพ์ทีวี (ไทย / อังกฤษ)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700, color: tokens.primaryText),
                        ),
                      ),
                      IconButton(
                        key: const Key('btn_close_keyboard_v2'),
                        tooltip: 'ปิด',
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).pop();
                        },
                        icon: Icon(Icons.close_rounded, color: tokens.mutedText),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _ctrl,
                    autofocus: true,
                    textInputAction: TextInputAction.send,
                    style: TextStyle(color: tokens.primaryText),
                    decoration: InputDecoration(
                      hintText: 'พิมพ์ข้อความ…',
                      filled: true,
                      fillColor: tokens.isLight
                          ? Colors.white.withValues(alpha: 0.80)
                          : Colors.white.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: tokens.glassBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: tokens.glassBorder),
                      ),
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
                            backgroundColor: tokens.cyanGlow,
                            foregroundColor: tokens.isLight ? Colors.white : const Color(0xFF080A14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          ),
                          onPressed: _send,
                          icon: const Icon(Icons.send_rounded, size: 18),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('ส่งไปทีวี', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: tokens.primaryText,
                            side: BorderSide(color: tokens.glassBorder),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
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
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            backgroundColor: tokens.purpleGlow.withValues(alpha: 0.24),
                            foregroundColor: tokens.primaryText,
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
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.primaryText,
                      side: BorderSide(color: tokens.glassBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _pasteAndSend,
                    icon: const Icon(Icons.content_paste_go_rounded, size: 18),
                    label: const Text('วางและส่งจากคลิปบอร์ด (รองรับลิงก์ YouTube)'),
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
