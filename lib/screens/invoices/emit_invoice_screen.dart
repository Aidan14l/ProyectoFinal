import '../extras/extra_screens.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/services/location_service.dart';
import '../../models/client_model.dart';
import '../../models/product_model.dart';
import '../../models/invoice_model.dart';
import '../../services/client_service.dart';
import '../../services/product_service.dart';
import '../../services/invoice_service.dart';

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

  String _encfType = '31'; // '31': Crédito Fiscal, '32': Consumo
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
      if (mounted) _showError('Error de GPS: $e');
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
        backgroundColor: Theme.of(context).colorScheme.errorContainer,
      ),
    );
  }

  double get _subtotal =>
      _selectedItems.fold(0.0, (sum, item) => sum + item.subtotal);
  double _itemItbis(SelectedInvoiceItem item) => _encfType == '44' ? 0.0 : item.itbis;
  double _itemTotal(SelectedInvoiceItem item) => item.subtotal + _itemItbis(item);
  double get _itbis =>
      _selectedItems.fold(0.0, (sum, item) => sum + _itemItbis(item));
  double get _total => _subtotal + _itbis;

  void _selectClient() async {
    final List<ClientModel> clients;
    try {
      clients = await _clientService.getClients();
    } catch (e) {
      if (mounted) _showError(e.toString());
      return;
    }
    if (!mounted) return;

    showModalBottomSheet(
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
  }

  void _selectProduct() async {
    final List<ProductModel> products;
    try {
      products = await _productService.getProducts();
    } catch (e) {
      if (mounted) _showError(e.toString());
      return;
    }
    if (!mounted) return;

    showModalBottomSheet(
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
  }

  Future<void> _emitInvoice() async {
    if (_isEmitting || _isGettingLocation) return;
    final client = _selectedClient;
    if (['31','44','45'].contains(_encfType) && (client == null || client.rnc.trim().isEmpty || client.name.trim().isEmpty)) {
      _showError('Seleccione un cliente con RNC y razón social.');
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
              taxRate: type == '44' ? 0.0 : item.product.itbisPercent,
              bienServicio: item.product.bienServicio,
              itbis: _itemItbis(item),
              subtotal: item.subtotal,
              total: _itemTotal(item),
            ),
          )
          .toList();

      final calculation = await _invoiceService.calculateInvoice(
        encfType: type,
        clientRnc: client?.rnc ?? '',
        clientName: client?.name ?? '',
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
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirmar factura'),
          content: Text(
            'Subtotal: RD\$ ${subtotal.toStringAsFixed(2)}\n'
            'ITBIS: RD\$ ${itbis.toStringAsFixed(2)}\n'
            'Total: RD\$ ${total.toStringAsFixed(2)}\n'
            '${(calculation['avisos'] is List ? calculation['avisos'] as List : []).join('\n')}',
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
      setState(() {
        _selectedItems.clear();
        _selectedClient = null;
      });
      final id = result.id;
      String? warning;
      if (!result.isFinal && (id == null || id.isEmpty)) {
        warning = 'La API no devolvió el ID. Consulte Mis facturas.';
      } else if (!result.isFinal) {
        try {
          while (mounted && !result.isFinal) {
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
              'Estado pendiente. Consulte Mis facturas sin volver a emitir.';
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
                if (warning != null) Text(warning),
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
      if (mounted)
        _showError(
          emitted
              ? 'Factura enviada. Consulte Mis facturas: $e'
              : 'Error en facturación: $e. Si intentó emitir, revise Mis facturas antes de repetir.',
        );
    } finally {
      if (mounted) setState(() => _isEmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Emitir Factura (e-CF)'), actions: [IconButton(tooltip: 'Borradores', icon: const Icon(Icons.drafts), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DraftsScreen()))), IconButton(tooltip: 'Tasas de cambio', icon: const Icon(Icons.currency_exchange), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RatesScreen())))]),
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
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButton<String>(value: _encfType, isExpanded: true, items: const [DropdownMenuItem(value:'31',child:Text('31 · Crédito fiscal')),DropdownMenuItem(value:'32',child:Text('32 · Consumo')),DropdownMenuItem(value:'44',child:Text('44 · Regímenes especiales')),DropdownMenuItem(value:'45',child:Text('45 · Gubernamental'))], onChanged: _isEmitting ? null : (v) => setState(() => _encfType = v!)),
                    if (false) Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text(
                              'Tipo 31\n(Crédito Fiscal)',
                              style: TextStyle(fontSize: 13),
                            ),
                            value: '31',
                            groupValue: _encfType,
                            onChanged: _isEmitting
                                ? null
                                : (val) {
                                    if (val != null)
                                      setState(() => _encfType = val);
                                  },
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text(
                              'Tipo 32\n(Consumo)',
                              style: TextStyle(fontSize: 13),
                            ),
                            value: '32',
                            groupValue: _encfType,
                            onChanged: _isEmitting
                                ? null
                                : (val) {
                                    if (val != null)
                                      setState(() => _encfType = val);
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
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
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
                    backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                    foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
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
                      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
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
                                      'Precio: RD\$ ${item.product.price.toStringAsFixed(2)} | ITBIS: RD\$ ${_itemItbis(item).toStringAsFixed(2)}',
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
                                'RD\$ ${_itemTotal(item).toStringAsFixed(2)}',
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
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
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
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Botón de emisión
            ElevatedButton.icon(
              onPressed: _isEmitting || _isGettingLocation
                  ? null
                  : _emitInvoice,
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
