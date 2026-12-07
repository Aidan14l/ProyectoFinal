import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../services/invoice_service.dart';

class QrVerifyScreen extends StatefulWidget {
  const QrVerifyScreen({super.key});

  @override
  State<QrVerifyScreen> createState() => _QrVerifyScreenState();
}

class _QrVerifyScreenState extends State<QrVerifyScreen> {
  final InvoiceService _invoiceService = InvoiceService();
  final TextEditingController _manualController = TextEditingController();
  
  bool _isProcessing = false;
  String? _resultText;

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }

  void _verifyInvoice(String code) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
      _resultText = null;
    });

    try {
      final invoice = await _invoiceService.getInvoiceById(code.trim());
      setState(() {
        _isProcessing = false;
        _resultText = 'Factura Encontrada:\n'
            'eNCF: ${invoice.encf ?? "Tipo " + invoice.encfType}\n'
            'Cliente: ${invoice.clientName}\n'
            'Estado DGII: ${invoice.status}\n'
            'Total: RD\$ ${invoice.total.toStringAsFixed(2)}';
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _resultText = 'Información escaneada:\n$code\n\n(Consulta en API: $e)';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verificar Comprobante (QR)'),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: MobileScanner(
              onDetect: (capture) {
                final List<Barcode> barcodes = capture.barcodes;
                for (final barcode in barcodes) {
                  if (barcode.rawValue != null) {
                    _verifyInvoice(barcode.rawValue!);
                    break;
                  }
                }
              },
            ),
          ),
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('O ingrese el código/eNCF manualmente:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _manualController,
                          decoration: const InputDecoration(
                            hintText: 'Ej. E310000000001',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (_manualController.text.trim().isNotEmpty) {
                            _verifyInvoice(_manualController.text.trim());
                          }
                        },
                        child: const Text('Verificar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isProcessing)
                    const Center(child: CircularProgressIndicator())
                  else if (_resultText != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Text(
                        _resultText!,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
