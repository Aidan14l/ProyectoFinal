import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/invoice_model.dart';
import '../../services/invoice_service.dart';
import '../../core/services/camera_service.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final InvoiceModel invoice;

  const InvoiceDetailScreen({super.key, required this.invoice});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  final InvoiceService _invoiceService = InvoiceService();
  late InvoiceModel _currentInvoice;
  bool _isCheckingStatus = false;
  bool _isLoadingDetail = false;
  XFile? _attachedPhoto;

  @override
  void initState() {
    super.initState();
    _currentInvoice = widget.invoice;
    _loadDetail();
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _loadDetail() async {
    final id = _currentInvoice.id;
    if (id == null || _isLoadingDetail || _isCheckingStatus) return;
    setState(() => _isLoadingDetail = true);
    try {
      final detail = await _invoiceService.getInvoiceById(id);
      if (!mounted) return;
      setState(() => _currentInvoice = detail);
    } catch (e) {
      _message('No se pudo cargar el detalle: $e');
    } finally {
      if (mounted) setState(() => _isLoadingDetail = false);
    }
  }

  Future<void> _checkStatus() async {
    final id = _currentInvoice.id;
    if (id == null || _isCheckingStatus || _isLoadingDetail) return;
    setState(() => _isCheckingStatus = true);
    try {
      await _invoiceService.checkDgiiStatus(id);
      final detail = await _invoiceService.getInvoiceById(id);
      if (!mounted) return;
      setState(() => _currentInvoice = detail);
      _message('Estado actualizado: ${_currentInvoice.status}');
    } catch (e) {
      _message('Error al verificar estado: $e');
    } finally {
      if (mounted) setState(() => _isCheckingStatus = false);
    }
  }

  Uri? get _pdfUri {
    final pdf = _currentInvoice.pdfUrl;
    if (pdf == null || pdf.trim().isEmpty) return null;
    final uri = Uri.tryParse(pdf.trim());
    if (uri == null) return null;
    final resolved = Uri.parse('https://factura.ia3x.com/apix/')
        .resolveUri(uri);
    if (resolved.scheme != 'https' && resolved.scheme != 'http') return null;
    return resolved;
  }

  Future<void> _openPdf() async {
    final uri = _pdfUri;
    if (uri == null) {
      _message('PDF no disponible.');
      return;
    }
    await _openLink(uri);
  }

  Future<void> _openLink(Uri uri) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _message('No se pudo abrir el enlace.');
      }
    } catch (e) {
      _message('Error al abrir enlace: $e');
    }
  }

  Future<void> _openMap() async {
    final lat = _currentInvoice.latitude;
    final lng = _currentInvoice.longitude;
    if (lat == null || lng == null) return;
    await _openLink(
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '$lat,$lng',
      }),
    );
  }

  void _shareInvoice() {
    final text =
        'Facturación Electrónica DGII (e-CF)\n'
        'Comprobante: ${_currentInvoice.encf ?? "Tipo " + _currentInvoice.encfType}\n'
        'Cliente: ${_currentInvoice.clientName}\n'
        'Total: RD\$ ${_currentInvoice.total.toStringAsFixed(2)}\n'
        'Estado: ${_currentInvoice.status}\n'
        '${_pdfUri != null ? "Ver PDF: $_pdfUri" : ""}';

    Share.share(
      text,
      subject: 'Comprobante Electrónico ${_currentInvoice.encf ?? ""}',
    );
  }

  void _attachPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Tomar Foto con Cámara'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Elegir de Galería'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (source != null) {
      final img = source == ImageSource.camera
          ? await CameraService.takePhoto()
          : await CameraService.pickImageFromGallery();

      if (!mounted) return;
      if (img != null) {
        setState(() {
          _attachedPhoto = img;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Foto seleccionada temporalmente. No se ha guardado en la factura.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de e-CF'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Compartir Factura',
            onPressed: _shareInvoice,
          ),
          if (_pdfUri != null)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Ver PDF',
              onPressed: _openPdf,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isLoadingDetail) const LinearProgressIndicator(),
            // Encabezado e-NCF y Estado
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      _currentInvoice.encf ??
                          'Tipo ${_currentInvoice.encfType}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueAccent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Chip(
                      label: Text(
                        'Estado DGII: ${_currentInvoice.status}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      backgroundColor:
                          _currentInvoice.status.toLowerCase() == 'aceptado'
                          ? Colors.green
                          : (_currentInvoice.status.toLowerCase() == 'rechazado'
                                ? Colors.red
                                : Colors.orange),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed:
                          _isCheckingStatus ||
                              _isLoadingDetail ||
                              _currentInvoice.id == null ||
                              _currentInvoice.isFinal
                          ? null
                          : _checkStatus,
                      icon: _isCheckingStatus
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                      label: Text(
                        _currentInvoice.isFinal
                            ? 'Estado final'
                            : 'Consultar Estado en DGII',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Información del Cliente
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Datos del Cliente:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const Divider(),
                    Text(
                      'Nombre / Razón Social: ${_currentInvoice.clientName}',
                    ),
                    Text('RNC / Cédula: ${_currentInvoice.clientRnc}'),
                    Text(
                      'Fecha de Emisión: ${dateFormat.format(_currentInvoice.createdAt)}',
                    ),
                    if (_currentInvoice.trackId != null)
                      Text('TrackId DGII: ${_currentInvoice.trackId}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Ubicación GPS
            if (_currentInvoice.latitude != null &&
                _currentInvoice.longitude != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.redAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Ubicación Emisión GPS: ${_currentInvoice.latitude!.toStringAsFixed(5)}, ${_currentInvoice.longitude!.toStringAsFixed(5)}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      IconButton(
                        onPressed: _openMap,
                        icon: const Icon(Icons.map_outlined),
                        tooltip: 'Abrir mapa',
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // Tabla de ítems
            const Text(
              'Ítems Facturados:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            _currentInvoice.items.isEmpty
                ? const Text('Sin detalle de ítems.')
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _currentInvoice.items.length,
                    itemBuilder: (ctx, idx) {
                      final item = _currentInvoice.items[idx];
                      return Card(
                        child: ListTile(
                          title: Text(
                            item.productName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${item.quantity} x RD\$ ${item.price.toStringAsFixed(2)} | ITBIS: RD\$ ${item.itbis.toStringAsFixed(2)}',
                          ),
                          trailing: Text(
                            'RD\$ ${item.total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
            const SizedBox(height: 12),

            // Resumen de Totales
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal:'),
                        Text(
                          'RD\$ ${_currentInvoice.subtotal.toStringAsFixed(2)}',
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('ITBIS:'),
                        Text(
                          'RD\$ ${_currentInvoice.itbis.toStringAsFixed(2)}',
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TOTAL:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          'RD\$ ${_currentInvoice.total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            color: Colors.blueAccent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Adjuntar Foto / Firma (Requisito Cámara y notas)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Foto temporal / Comprobante físico:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_attachedPhoto != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_attachedPhoto!.path),
                          height: 180,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _attachPhoto,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(
                        _attachedPhoto == null
                            ? 'Adjuntar Foto / Firma'
                            : 'Cambiar Foto',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Acciones directas
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _shareInvoice,
                    icon: const Icon(Icons.send),
                    label: const Text('COMPARTIR'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                if (_pdfUri != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _openPdf,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('ABRIR PDF'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
