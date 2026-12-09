import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../protocol/discovery_parser.dart';
import '../../state/remote_controller_v10.dart';
import '../../theme/app_theme_v2.dart';

class DiscoveryPairingSheetV10 extends StatefulWidget {
  const DiscoveryPairingSheetV10({super.key, required this.controller});

  final RemoteControllerV10 controller;

  @override
  State<DiscoveryPairingSheetV10> createState() => _DiscoveryPairingSheetV10State();
}

class _DiscoveryPairingSheetV10State extends State<DiscoveryPairingSheetV10> {
  final TextEditingController _ipCtrl = TextEditingController();
  final TextEditingController _pinCtrl = TextEditingController();
  late final TextEditingController _macCtrl =
      TextEditingController(text: widget.controller.savedMacAddress);
  bool _awaitingPin = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.scanWifi();
    });
  }

  @override
  void dispose() {
    _ipCtrl.dispose();
    _pinCtrl.dispose();
    _macCtrl.dispose();
    super.dispose();
  }

  Future<void> _connectOrPair(TvDevice tv) async {
    HapticFeedback.selectionClick();
    if (widget.controller.isPaired(tv.ip)) {
      await widget.controller.selectTv(tv);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final started = await widget.controller.startPairing(tv);
    if (started && mounted) {
      setState(() => _awaitingPin = true);
    }
  }

  Future<void> _submitPin() async {
    HapticFeedback.mediumImpact();
    final ok = await widget.controller.submitPairingPin(_pinCtrl.text);
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColorsV2>()!;
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _awaitingPin ? 'กรอกรหัส 6 หลักบนจอทีวี' : 'เชื่อมต่อและจับคู่ทีวี',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    if (!_awaitingPin)
                      IconButton(
                        tooltip: 'ค้นหาซ้ำ',
                        onPressed: ctrl.isScanning
                            ? null
                            : () {
                                HapticFeedback.lightImpact();
                                ctrl.scanWifi();
                              },
                        icon: ctrl.isScanning
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh_rounded),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (ctrl.errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: tokens.powerRed.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.powerRed),
                    ),
                    child: Text(ctrl.errorMessage!),
                  ),
                if (_awaitingPin) ...[
                  Text(
                    'ดูรหัส 6 ตัว (0-9, A-F) ที่ปรากฏบนหน้าจอทีวี แล้วกรอกด้านล่าง',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: tokens.mutedText),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pinCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'รหัสจับคู่ 6 ตัว (เช่น 2C39B4)',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _submitPin(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            await ctrl.cancelPairing();
                            if (mounted) setState(() => _awaitingPin = false);
                          },
                          child: const Text('ยกเลิก'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _submitPin,
                          child: const Text('ยืนยันรหัส'),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  if (ctrl.discoveredTvs.isEmpty && !ctrl.isScanning)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'ยังไม่พบทีวีในวง Wi-Fi เดียวกัน ลองกดค้นหาซ้ำหรือกรอก IP ด้านล่าง',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: tokens.mutedText),
                      ),
                    ),
                  for (final tv in ctrl.discoveredTvs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: tokens.controlFill,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: ctrl.activeTv?.ip == tv.ip ? tokens.cyanGlow : tokens.glassBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.tv_rounded,
                              color: ctrl.isPaired(tv.ip) ? tokens.onlineGreen : tokens.cyanGlow,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tv.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  Text(
                                    '${tv.ip} • ${ctrl.isPaired(tv.ip) ? 'จับคู่แล้ว' : 'ยังไม่จับคู่'}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: tokens.mutedText),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () => _connectOrPair(tv),
                              child: Text(ctrl.isPaired(tv.ip) ? 'เชื่อมต่อ' : 'เริ่มจับคู่'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ipCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'กรอก IP ทีวีเอง (เช่น 192.168.1.52)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final ip = _ipCtrl.text.trim();
                          if (ip.isEmpty) return;
                          _connectOrPair(TvDevice(ip: ip, name: ip));
                        },
                        child: const Text('เริ่มจับคู่'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Text(
                    'ปลุกทีวีผ่าน Wi-Fi (Wake-on-LAN)',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('input_wol_mac_v10'),
                          controller: _macCtrl,
                          decoration: const InputDecoration(
                            labelText: 'MAC Address ทีวี',
                            hintText: '10:2D:41:73:29:E5',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        key: const Key('btn_save_wol_v10'),
                        onPressed: () async {
                          await ctrl.saveMacAddress(_macCtrl.text);
                        },
                        child: const Text('บันทึก'),
                      ),
                      const SizedBox(width: 6),
                      FilledButton.tonal(
                        key: const Key('btn_wake_wol_v10'),
                        onPressed: () async {
                          await ctrl.saveMacAddress(_macCtrl.text);
                          await ctrl.wakeTvViaWol();
                        },
                        child: const Text('ปลุก'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
