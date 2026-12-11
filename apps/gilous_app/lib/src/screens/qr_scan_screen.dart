import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/wifi_local_service.dart';
import '../theme/gilous_theme.dart';

/// Ecran de scan QR code pour rejoindre une partie Wi-Fi locale (Section 4 & 8.B).
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final TextEditingController _manualController = TextEditingController();
  bool _handled = false;
  String? _errorMessage;

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }

  void _trySubmit(String raw) {
    if (_handled) return;
    final parsed = parseWifiQrPayload(raw);
    if (parsed == null) {
      setState(() {
        _errorMessage =
            'Lien ou QR code Wi-Fi local invalide (localhost, 127.x et 0.0.0.0 refusés).';
      });
      return;
    }
    _handled = true;
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner le QR code')),
      body: Column(
        children: <Widget>[
          Expanded(
            flex: 3,
            child: MobileScanner(
              onDetect: (capture) {
                for (final barcode in capture.barcodes) {
                  final raw = barcode.rawValue;
                  if (raw != null) _trySubmit(raw);
                }
              },
              errorBuilder: (context, error) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Caméra indisponible ($error).\nCollez le lien d\'invitation ci-dessous.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: GilousColors.textMuted),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  controller: _manualController,
                  decoration: InputDecoration(
                    labelText: 'Ou coller le lien / QR brut',
                    hintText: 'http://192.168.1.15:8765/join?c=ABC234',
                    errorText: _errorMessage,
                    filled: true,
                    fillColor: GilousColors.indigoCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () => _trySubmit(_manualController.text),
                  child: const Text('Valider le lien'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
