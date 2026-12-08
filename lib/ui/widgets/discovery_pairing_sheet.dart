import 'package:material_ui/material_ui.dart';

import '../../protocol/discovery_parser.dart';
import '../../state/remote_controller.dart';
import '../../theme/app_theme.dart';

class DiscoveryPairingSheet extends StatefulWidget {
  const DiscoveryPairingSheet({super.key, required this.controller});

  final RemoteController controller;

  @override
  State<DiscoveryPairingSheet> createState() => _DiscoveryPairingSheetState();
}

class _DiscoveryPairingSheetState extends State<DiscoveryPairingSheet> {
  final TextEditingController _ipCtrl = TextEditingController();
  final TextEditingController _pinCtrl = TextEditingController();
  bool _awaitingPin = false;

  @override
  void initState() {
    super.initState();
    widget.controller.scanWifi();
  }

  @override
  void dispose() {
    _ipCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _connectOrPair(TvDevice tv) async {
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
    final ok = await widget.controller.submitPairingPin(_pinCtrl.text);
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RemoteThemeColors>()!;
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
                    Text(
                      _awaitingPin ? 'กรอกรหัส PIN 6 หลักบนหน้าจอทีวี' : 'ค้นหาทีวีในวง Wi-Fi เดียวกัน',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    if (!_awaitingPin)
                      IconButton(
                        tooltip: 'สแกนซ้ำ',
                        onPressed: ctrl.isScanning ? null : ctrl.scanWifi,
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
                    'ดูรหัสตัวเลข/ตัวอักษร 6 หลักที่มุมหน้าจอทีวี แล้วกรอกด้านล่าง (ครั้งเดียว)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: tokens.mutedText),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pinCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'รหัส PIN 6 หลัก (เช่น A1B2C3)',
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
                            await ctrl.cancelPairing();
                            if (mounted) setState(() => _awaitingPin = false);
                          },
                          child: const Text('ย้อนกลับ'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _submitPin,
                          child: const Text('ยืนยันจับคู่'),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  if (ctrl.discoveredTvs.isEmpty && !ctrl.isScanning)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'ยังไม่พบทีวี ลองกดรีเฟรชหรือกรอก IP ด้านล่าง',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: tokens.mutedText),
                      ),
                    ),
                  for (final tv in ctrl.discoveredTvs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: ctrl.activeTv?.ip == tv.ip
                                ? tokens.accent
                                : tokens.controlBorder,
                          ),
                        ),
                        tileColor: tokens.controlSurface,
                        leading: Icon(
                          Icons.tv_rounded,
                          color: ctrl.isPaired(tv.ip) ? tokens.connectedGreen : tokens.accent,
                        ),
                        title: Text(tv.displayName),
                        subtitle: Text(
                          '${tv.ip} • ${ctrl.isPaired(tv.ip) ? 'จับคู่แล้ว (แตะเพื่อเชื่อม)' : 'แตะเพื่อจับคู่ PIN'}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _connectOrPair(tv),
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
                            labelText: 'ใส่ IP ทีวีเอง (เช่น 192.168.1.52)',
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
                        child: const Text('เชื่อมต่อ'),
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
