import '../extras/extra_screens.dart';
import '../../core/network/api_client.dart';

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
  List<Map<String, dynamic>> _attachments = [];
  bool _uploading = false;
  bool _sharing = false;
  Future<void> _loadAttachments() async {
    final id = _currentInvoice.id;
    if (id == null) return;
    try {
      final items = await _invoiceService.getAttachments(id);
      if (mounted) setState(() => _attachments = items);
    } catch (e) { _message('Adjuntos: $e'); }
  }

  @override
  void initState() {
    super.initState();
    _currentInvoice = widget.invoice;
    _loadDetail();
    _loadAttachments();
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
      while (mounted && !_currentInvoice.isFinal) {
        final detail = await _invoiceService.checkDgiiStatus(id, current: _currentInvoice);
        if (!mounted) return;
        setState(() => _currentInvoice = detail);
        if (!detail.isFinal) await Future<void>.delayed(const Duration(seconds: 5));
      }
      if (!mounted) return;
      _message('Estado actualizado: ${_currentInvoice.status}');
    } catch (e) {
      _message('Error al verificar estado: $e');
    } finally {
      if (mounted) setState(() => _isCheckingStatus = false);
    }
  }

  bool _isDownloadingPdf = false;
  bool get _hasPdf => _currentInvoice.id?.isNotEmpty == true;

  Future<void> _openPdf() async {
    if (_isDownloadingPdf || !_hasPdf) return;
    setState(() => _isDownloadingPdf = true);
    try {
      final bytes = await _invoiceService.downloadPdf(_currentInvoice.id!);
      if (!mounted) return;
      if (ApiClient.cachedReads.value.contains('/facturas/${Uri.encodeComponent(_currentInvoice.id!)}/pdf')) {
        _message('Mostrando el PDF guardado anteriormente.');
      }
      await Navigator.push(context, MaterialPageRoute(builder: (_) => PdfScreen(bytes: bytes)));
    } catch (e) {
      _message('No se pudo descargar PDF: $e');
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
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

  Future<void> _shareInvoice() async {
    final id = _currentInvoice.id;
    if (id == null || _sharing) return;
    setState(() => _sharing = true);
    try {
      final url = await _invoiceService.shareLink(id);
      if (mounted) await Share.share(url, subject: 'Factura electrónica');
    } catch (e) { _message('No se pudo compartir: $e'); }
    finally { if (mounted) setState(() => _sharing = false); }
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
        final id = _currentInvoice.id;
        if (id == null || _uploading) return;
        setState(() => _uploading = true);
        try {
          final item = await _invoiceService.uploadAttachment(id, img.path);
          if (mounted) setState(() => _attachments.add(item));
          _message('Foto guardada en la factura');
        } catch (e) { _message('No se pudo guardar: $e'); }
        finally { if (mounted) setState(() => _uploading = false); }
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
          if (_currentInvoice.id != null) PopupMenuButton<String>(
            onSelected: (v) async {
              final id = _currentInvoice.id!;
              final type = _currentInvoice.encfType;
              if (v != 'firma' && !NoteScreen.supportsInvoiceType(type)) return;
              final changed = await Navigator.push<bool>(context,
                MaterialPageRoute<bool>(builder: (_) => v == 'firma'
                  ? SignatureScreen(id: id)
                  : NoteScreen(id: id, credit: v == 'credito', invoiceType: type)));
              if (mounted && changed == true) { await _loadDetail(); await _loadAttachments(); }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'firma', child: Text('Firma dibujada')),
              if (NoteScreen.supportsInvoiceType(_currentInvoice.encfType)) ...[
                const PopupMenuItem(value: 'credito', child: Text('Nota de crédito')),
                const PopupMenuItem(value: 'debito', child: Text('Nota de débito')),
              ],
            ],
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Compartir Factura',
            onPressed: _sharing ? null : _shareInvoice,
          ),
          if (_hasPdf)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Ver PDF',
              onPressed: _isDownloadingPdf ? null : _openPdf,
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
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            color: Theme.of(context).colorScheme.primary,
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
                      'Adjuntos de factura:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final item in _attachments)
                      Padding(padding: const EdgeInsets.only(bottom: 8), child: Image.network(item['url'].toString(), height: 180, fit: BoxFit.contain, errorBuilder: (_, error, stack) => const Text('No se pudo cargar la imagen'))),
                    OutlinedButton.icon(
                      onPressed: _uploading || _attachments.length >= 5 ? null : _attachPhoto,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(_uploading ? 'Guardando...' : 'Adjuntar foto (${_attachments.length}/5)'),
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
                    onPressed: _sharing ? null : _shareInvoice,
                    icon: const Icon(Icons.send),
                    label: const Text('COMPARTIR'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                if (_hasPdf) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isDownloadingPdf ? null : _openPdf,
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
