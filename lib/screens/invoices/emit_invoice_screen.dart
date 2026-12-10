import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/services/location_service.dart';
import '../../models/client_model.dart';
import '../../models/product_model.dart';
import '../../models/invoice_model.dart';
import '../../services/client_service.dart';
import '../../services/product_service.dart';
import '../../services/invoice_service.dart';
import '../../core/services/draft_service.dart';
import 'proforma_pdf.dart';

class SelectedInvoiceItem {
  final ProductModel product;
  int quantity;

  SelectedInvoiceItem({required this.product, this.quantity = 1});

  double get subtotal => product.price * quantity;
  double get itbis => subtotal * product.itbisRate;
  double get total => subtotal + itbis;
}

class EmitInvoiceScreen extends StatefulWidget {
  const EmitInvoiceScreen({super.key});

  @override
  State<EmitInvoiceScreen> createState() => _EmitInvoiceScreenState();
}

class _EmitInvoiceScreenState extends State<EmitInvoiceScreen> {
  final ClientService _clientService = ClientService();
  final ProductService _productService = ProductService();
  final InvoiceService _invoiceService = InvoiceService();
  final DraftService _draftService = DraftService();

  String _encfType = '31'; // '31', '32', '44', '45'
  ClientModel? _selectedClient;
  final List<SelectedInvoiceItem> _selectedItems = [];

  Position? _currentPosition;
  bool _isGettingLocation = false;
  bool _isEmitting = false;

  @override
  void initState() {
    super.initState();
    _fetchLocation();
  }

  Future<void> _fetchLocation() async {
    if (!mounted) return;
    setState(() {
      _isGettingLocation = true;
      _currentPosition = null;
    });
    try {
      final pos = await LocationService.getCurrentLocation();
      if (!mounted) return;
      setState(() => _currentPosition = pos);
    } catch (e) {
      if (mounted) {
        _showError('Error de GPS: $e');
      }
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  double get _subtotal =>
      _selectedItems.fold(0.0, (sum, item) => sum + item.subtotal);
  double get _itbis =>
      _selectedItems.fold(0.0, (sum, item) => sum + item.itbis);
  double get _total => _subtotal + _itbis;

  Future<void> _selectClient() async {
    try {
      final clients = await _clientService.getClients();
      if (!mounted) return;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          builder: (_, scrollController) => Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Seleccionar Cliente',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(),
              Expanded(
                child: clients.isEmpty
                    ? const Center(child: Text('No hay clientes registrados.'))
                    : ListView.builder(
                  controller: scrollController,
                  itemCount: clients.length,
                  itemBuilder: (c, idx) {
                    final cli = clients[idx];
                    return ListTile(
                      title: Text(
                        cli.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('RNC: ${cli.rnc}'),
                      onTap: () {
                        setState(() {
                          _selectedClient = cli;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      _showError('No se pudieron cargar los clientes: $e');
    }
  }

  Future<void> _selectProduct() async {
    try {
      final products = await _productService.getProducts();
      if (!mounted) return;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          builder: (_, scrollController) => Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Agregar Producto',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(),
              Expanded(
                child: products.isEmpty
                    ? const Center(child: Text('No hay productos disponibles.'))
                    : ListView.builder(
                  controller: scrollController,
                  itemCount: products.length,
                  itemBuilder: (c, idx) {
                    final prod = products[idx];
                    return ListTile(
                      title: Text(
                        prod.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${prod.tipo == 'servicio' ? 'Servicio' : 'Bien'} | '
                            'Código: ${prod.code} | RD\$ ${prod.price.toStringAsFixed(2)}',
                      ),
                      trailing: const Icon(
                        Icons.add_circle_outline,
                        color: Colors.blueAccent,
                      ),
                      onTap: () {
                        setState(() {
                          final existingIdx = _selectedItems.indexWhere(
                                (i) => i.product.id == prod.id,
                          );
                          if (existingIdx >= 0) {
                            _selectedItems[existingIdx].quantity++;
                          } else {
                            _selectedItems.add(
                              SelectedInvoiceItem(product: prod),
                            );
                          }
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      _showError('No se pudieron cargar los productos: $e');
    }
  }

  /// Guardar borrador
  Future<void> _saveDraft() async {
    if (_selectedItems.isEmpty && _selectedClient == null) {
      _showError('No hay nada que guardar en el borrador.');
      return;
    }
    final draft = {
      'encfType': _encfType,
      'client': _selectedClient?.toJson(),
      'items': _selectedItems
          .map((i) => {'product': i.product.toJson(), 'qty': i.quantity})
          .toList(),
    };
    await _draftService.saveDraft(draft);
    _showSuccess('Borrador guardado');
  }

  /// Retomar borrador
  Future<void> _loadDraft() async {
    final draft = await _draftService.loadDraft();
    if (!mounted) return;
    if (draft == null) {
      _showError('No hay borrador guardado.');
      return;
    }
    setState(() {
      _encfType = draft['encfType']?.toString() ?? '31';
      final c = draft['client'];
      _selectedClient =
      c is Map ? ClientModel.fromJson(Map<String, dynamic>.from(c)) : null;
      _selectedItems.clear();
      final items = draft['items'];
      if (items is List) {
        for (final raw in items) {
          final m = Map<String, dynamic>.from(raw as Map);
          final prod = ProductModel.fromJson(
            Map<String, dynamic>.from(m['product'] as Map),
          );
          final qty = int.tryParse(m['qty'].toString()) ?? 1;
          _selectedItems.add(SelectedInvoiceItem(product: prod, quantity: qty));
        }
      }
    });
    _showSuccess('Borrador recuperado');
  }

  /// Imprimir proforma (no fiscal)
  Future<void> _printProforma() async {
    if (_selectedItems.isEmpty) {
      _showError('Agregue al menos un producto.');
      return;
    }
    try {
      await ProformaPdf.printProforma(
        context: context,
        encfType: _encfType,
        client: _selectedClient,
        items: _selectedItems,
        subtotal: _subtotal,
        itbis: _itbis,
        total: _total,
      );
    } catch (e) {
      _showError('No se pudo generar la proforma: $e');
    }
  }

  Future<void> _emitInvoice() async {
    if (_isEmitting || _isGettingLocation) return;

    final client = _selectedClient;
    // Tipos 31, 44 y 45 requieren cliente. El 32 permite consumidor final.
    if ((_encfType == '31' || _encfType == '44' || _encfType == '45') &&
        client == null) {
      _showError('Por favor seleccione un cliente.');
      return;
    }
    if (_selectedItems.isEmpty) {
      _showError('Agregue al menos un producto.');
      return;
    }

    final type = _encfType;
    setState(() => _isEmitting = true);
    bool emitted = false;

    try {
      final items = _selectedItems
          .map(
            (item) => InvoiceItemModel(
          productId: item.product.id,
          productName: item.product.name,
          quantity: item.quantity,
          price: item.product.price,
          taxRate: item.product.itbisPercent,
          itbis: item.itbis,
          subtotal: item.subtotal,
          total: item.total,
          bienServicio: item.product.tipo == 'servicio' ? 2 : 1,
        ),
      )
          .toList();

      final calculation = await _invoiceService.calculateInvoice(
        encfType: type,
        items: items,
      );
      if (!mounted) return;

      double readTotal(String key) {
        final value = double.tryParse(calculation[key]?.toString() ?? '');
        if (value == null || !value.isFinite) {
          throw FormatException('El cálculo no devolvió un $key válido');
        }
        return value;
      }

      final subtotal = readTotal('subtotal');
      final itbis = readTotal('itbis');
      final total = readTotal('total');

      final avisos = (calculation['avisos'] is List
          ? calculation['avisos'] as List
          : const [])
          .join('\n');

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirmar factura'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Subtotal: RD\$ ${subtotal.toStringAsFixed(2)}'),
                Text('ITBIS: RD\$ ${itbis.toStringAsFixed(2)}'),
                Text('Total: RD\$ ${total.toStringAsFixed(2)}'),
                if (avisos.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(avisos, style: const TextStyle(color: Colors.orange)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Emitir'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;

      await _fetchLocation();
      if (!mounted) return;
      final position = _currentPosition;
      if (position == null) {
        _showError('No se pudo obtener la ubicación GPS real.');
        return;
      }

      var result = await _invoiceService.emitInvoice(
        encfType: type,
        clientRnc: client?.rnc ?? '',
        clientName: client?.name ?? '',
        items: items,
        subtotal: subtotal,
        itbis: itbis,
        total: total,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      emitted = true;
      if (!mounted) return;

      // Limpiar borrador tras emitir
      await _draftService.clearDraft();

      setState(() {
        _selectedItems.clear();
        _selectedClient = null;
      });

      final id = result.id;
      String? warning;
      if (!result.isFinal && (id == null || id.isEmpty)) {
        warning = 'La API no devolvió el ID. Consulte Mis facturas.';
      } else if (!result.isFinal) {
        // Polling hasta estado final (máx. 5 intentos × 5s = 25s)
        try {
          for (int attempt = 0; attempt < 5 && !result.isFinal; attempt++) {
            await Future<void>.delayed(const Duration(seconds: 5));
            if (!mounted) return;
            result = await _invoiceService.checkDgiiStatus(id!, current: result);
            if (!mounted) return;
          }
        } catch (e) {
          warning = 'No se pudo continuar consultando: $e';
        }
        if (!result.isFinal) {
          warning ??=
          'Estado pendiente tras 25s. Consulte Mis facturas sin volver a emitir.';
        }
      }

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Respuesta DGII'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tipo e-CF: $type'),
                Text('Cliente: ${client?.name ?? 'Consumidor final'}'),
                Text('Estado DGII: ${result.status}'),
                if (result.encf != null) Text('e-NCF: ${result.encf}'),
                if (result.trackId != null) Text('TrackId: ${result.trackId}'),
                Text('Total API: RD\$ ${result.total.toStringAsFixed(2)}'),
                if (warning != null) ...[
                  const SizedBox(height: 8),
                  Text(warning, style: const TextStyle(color: Colors.orange)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        _showError(
          emitted
              ? 'Factura enviada. Consulte Mis facturas: $e'
              : 'Error en facturación: $e. Si intentó emitir, revise Mis facturas antes de repetir.',
        );
      }
    } finally {
      if (mounted) setState(() => _isEmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Emitir Factura (e-CF)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Selección Tipo Comprobante
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tipo de Comprobante Electrónico:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Tipo 31\n(Crédito Fiscal)',
                                style: TextStyle(fontSize: 12)),
                            value: '31',
                            groupValue: _encfType,
                            onChanged: _isEmitting
                                ? null
                                : (val) {
                              if (val != null) {
                                setState(() => _encfType = val);
                              }
                            },
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Tipo 32\n(Consumo)',
                                style: TextStyle(fontSize: 12)),
                            value: '32',
                            groupValue: _encfType,
                            onChanged: _isEmitting
                                ? null
                                : (val) {
                              if (val != null) {
                                setState(() => _encfType = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Tipo 44\n(Rég. Especial)',
                                style: TextStyle(fontSize: 12)),
                            value: '44',
                            groupValue: _encfType,
                            onChanged: _isEmitting
                                ? null
                                : (val) {
                              if (val != null) {
                                setState(() => _encfType = val);
                              }
                            },
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Tipo 45\n(Gubernamental)',
                                style: TextStyle(fontSize: 12)),
                            value: '45',
                            groupValue: _encfType,
                            onChanged: _isEmitting
                                ? null
                                : (val) {
                              if (val != null) {
                                setState(() => _encfType = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Selección de Cliente
            Card(
              elevation: 2,
              child: ListTile(
                leading: const Icon(Icons.person, color: Colors.blueAccent),
                title: Text(
                  _selectedClient != null
                      ? _selectedClient!.name
                      : 'Seleccionar Cliente',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  _selectedClient != null
                      ? 'RNC: ${_selectedClient!.rnc}'
                      : 'Toque para elegir o buscar cliente',
                ),
                trailing: OutlinedButton(
                  onPressed: _isEmitting ? null : _selectClient,
                  child: Text(_selectedClient == null ? 'ELEGIR' : 'CAMBIAR'),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Ubicación GPS
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.blueAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isGettingLocation
                          ? 'Capturando GPS real...'
                          : _currentPosition != null
                          ? 'GPS: ${_currentPosition!.latitude.toStringAsFixed(5)}, ${_currentPosition!.longitude.toStringAsFixed(5)}'
                          : 'Ubicación GPS no disponible',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 20),
                    onPressed: _isEmitting || _isGettingLocation
                        ? null
                        : _fetchLocation,
                    tooltip: 'Actualizar GPS',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Ítems de la factura
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ítems / Productos:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                ElevatedButton.icon(
                  onPressed: _isEmitting ? null : _selectProduct,
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: const Text('Agregar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            _selectedItems.isEmpty
                ? Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('No hay productos agregados'),
            )
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _selectedItems.length,
              itemBuilder: (ctx, idx) {
                final item = _selectedItems[idx];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.product.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Precio: RD\$ ${item.product.price.toStringAsFixed(2)} | ITBIS: RD\$ ${item.itbis.toStringAsFixed(2)}',
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                size: 20,
                              ),
                              onPressed: _isEmitting
                                  ? null
                                  : () {
                                setState(() {
                                  if (item.quantity > 1) {
                                    item.quantity--;
                                  } else {
                                    _selectedItems.removeAt(idx);
                                  }
                                });
                              },
                            ),
                            Text(
                              '${item.quantity}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.add_circle_outline,
                                size: 20,
                              ),
                              onPressed: _isEmitting
                                  ? null
                                  : () {
                                setState(() {
                                  item.quantity++;
                                });
                              },
                            ),
                          ],
                        ),
                        Text(
                          'RD\$ ${item.total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Resumen de Totales
            Card(
              color: Colors.grey.shade100,
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal:'),
                        Text(
                          'RD\$ ${_subtotal.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('ITBIS:'),
                        Text(
                          'RD\$ ${_itbis.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 15),
                        ),
                      ],
                    ),
                    const Divider(height: 20, thickness: 1.5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TOTAL A PAGAR:',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'RD\$ ${_total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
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

            // Acciones de borrador / proforma
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isEmitting ? null : _saveDraft,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Borrador'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isEmitting ? null : _loadDraft,
                    icon: const Icon(Icons.restore, size: 18),
                    label: const Text('Retomar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isEmitting ? null : _printProforma,
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Proforma'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Botón de emisión
            ElevatedButton.icon(
              onPressed:
              _isEmitting || _isGettingLocation ? null : _emitInvoice,
              icon: _isEmitting
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Icon(Icons.send_rounded),
              label: Text(
                _isEmitting
                    ? 'PROCESANDO FACTURA...'
                    : 'EMITIR FACTURA ELECTRÓNICA',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}