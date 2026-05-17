import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  MobileScannerController cameraController = MobileScannerController();
  bool _scanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scanner le QR Code'),
        backgroundColor: const Color(0xFF0A0F1A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => cameraController.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) {
              if (_scanned) return;
              final barcodes = capture.barcodes;
              if (barcodes.isNotEmpty) {
                final code = barcodes.first.rawValue;
                if (code != null && code.isNotEmpty) {
                  setState(() => _scanned = true);
                  Navigator.pop(context, code.toUpperCase());
                }
              }
            },
          ),

          // Overlay avec cadre
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE8782A), width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  // Coins decoratifs
                  Positioned(
                    top: -2, left: -2,
                    child: Container(width: 30, height: 30,
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: Color(0xFFE8782A), width: 4), left: BorderSide(color: Color(0xFFE8782A), width: 4)),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -2, right: -2,
                    child: Container(width: 30, height: 30,
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: Color(0xFFE8782A), width: 4), right: BorderSide(color: Color(0xFFE8782A), width: 4)),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -2, left: -2,
                    child: Container(width: 30, height: 30,
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: Color(0xFFE8782A), width: 4), left: BorderSide(color: Color(0xFFE8782A), width: 4)),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -2, right: -2,
                    child: Container(width: 30, height: 30,
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: Color(0xFFE8782A), width: 4), right: BorderSide(color: Color(0xFFE8782A), width: 4)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Instructions
          Positioned(
            bottom: 60,
            left: 0, right: 0,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Placez le QR code dans le cadre',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }
}