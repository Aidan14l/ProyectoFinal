import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/invoice_service.dart';
import '../../models/invoice_model.dart';

class QrVerifyScreen extends StatefulWidget {
  const QrVerifyScreen({super.key});

  @override
  State<QrVerifyScreen> createState() => _QrVerifyScreenState();
}

class _QrVerifyScreenState extends State<QrVerifyScreen> {
  final InvoiceService _invoiceService = InvoiceService();

  final TextEditingController _manualController = TextEditingController();

  final MobileScannerController _scannerController = MobileScannerController();

  bool _isProcessing = false;
  bool _hasScanned = false;

  String? _resultText;
  Uri? _verificationUrl;

  @override
  void dispose() {
    _manualController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  /// Verificar código escaneado o ingresado manualmente
  Future<void> _verifyInvoice(String code) async {
    code = code.trim();

    if (_isProcessing || code.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _hasScanned = true;
      _resultText = null;
      _verificationUrl = null;
    });

    try {
      final uri = Uri.tryParse(code);

      // Verificar si el QR contiene una URL
      if (uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty) {
        final host = uri.host.toLowerCase();

        final isDgii = host == 'dgii.gov.do' || host.endsWith('.dgii.gov.do');

        if (!mounted) return;

        setState(() {
          if (isDgii && uri.scheme == 'https') {
            _verificationUrl = uri;
            _resultText =
                'Enlace de consulta DGII detectado.\n'
                'Abra el enlace para verificar el comprobante.';
          } else {
            _resultText =
                'Enlace escaneado:\n$code\n\n'
                'No corresponde a un enlace HTTPS oficial de la DGII.';
          }
        });

        return;
      }

      InvoiceModel invoice;

      // Buscar por e-NCF
      if (RegExp(r'^E\d{12}$', caseSensitive: false).hasMatch(code)) {
        final invoices = await _invoiceService.getInvoices(
          query: code.toUpperCase(),
        );

        final matches = invoices.where(
          (item) => item.encf?.toUpperCase() == code.toUpperCase(),
        );

        if (matches.isEmpty) {
          throw Exception('No se encontró el comprobante.');
        }

        invoice = matches.first;
      } else {
        // Buscar por ID interno
        invoice = await _invoiceService.getInvoiceById(
          Uri.encodeComponent(code),
        );
      }

      if (!mounted) return;

      setState(() {
        _resultText =
            'Factura encontrada:\n\n'
            'e-NCF: ${invoice.encf ?? "No disponible"}\n'
            'Cliente: ${invoice.clientName}\n'
            'Estado registrado: ${invoice.status}\n'
            'Total: RD\$ ${invoice.total.toStringAsFixed(2)}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _resultText =
            'Código leído:\n$code\n\n'
            'No se pudo verificar el comprobante:\n$e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  /// Procesar únicamente un código por escaneo
  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing || _hasScanned) return;

    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue;

      if (code != null && code.trim().isNotEmpty) {
        _verifyInvoice(code);
        break;
      }
    }
  }

  /// Permitir escanear otro código
  void _resetScanner() {
    if (_isProcessing) return;

    setState(() {
      _hasScanned = false;
      _resultText = null;
      _verificationUrl = null;
      _manualController.clear();
    });
  }

  /// Abrir enlace oficial de consulta DGII
  Future<void> _openVerificationUrl() async {
    final uri = _verificationUrl;

    if (uri == null) return;

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened) {
        throw Exception('No se pudo abrir el enlace.');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificar Comprobante (QR)')),

      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _scannerController,
                  onDetect: _onDetect,
                ),

                Center(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _hasScanned ? Colors.green : Colors.white,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            flex: 3,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Escanee un QR o ingrese el e-NCF manualmente.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _manualController,
                          enabled: !_isProcessing,
                          decoration: const InputDecoration(
                            hintText: 'Ej. E310000000001',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: _verifyInvoice,
                        ),
                      ),

                      const SizedBox(width: 8),

                      ElevatedButton(
                        onPressed: _isProcessing
                            ? null
                            : () => _verifyInvoice(_manualController.text),
                        child: const Text('Verificar'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  if (_isProcessing)
                    const Center(child: CircularProgressIndicator()),

                  if (!_isProcessing && _resultText != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Text(
                        _resultText!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                  if (_verificationUrl != null) ...[
                    const SizedBox(height: 12),

                    ElevatedButton.icon(
                      onPressed: _openVerificationUrl,
                      icon: const Icon(Icons.open_in_browser),
                      label: const Text('Consultar en DGII'),
                    ),
                  ],

                  if (_hasScanned && !_isProcessing) ...[
                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: _resetScanner,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Escanear otro código'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
