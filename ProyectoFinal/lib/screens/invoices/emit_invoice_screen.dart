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
    setState(() {
      _isGettingLocation = true;
    });

    final pos = await LocationService.getCurrentLocation();

    setState(() {
      _currentPosition = pos;
      _isGettingLocation = false;
    });
  }

  double get _subtotal => _selectedItems.fold(0.0, (sum, item) => sum + item.subtotal);
  double get _itbis => _selectedItems.fold(0.0, (sum, item) => sum + item.itbis);
  double get _total => _subtotal + _itbis;

  void _selectClient() async {
    final clients = await _clientService.getClients();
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
                          title: Text(cli.name, style: const TextStyle(fontWeight: FontWeight.bold)),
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
    final products = await _productService.getProducts();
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
                          title: Text(prod.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Código: ${prod.code} | RD\$ ${prod.price.toStringAsFixed(2)}'),
                          trailing: const Icon(Icons.add_circle_outline, color: Colors.blueAccent),
                          onTap: () {
                            setState(() {
                              final existingIdx = _selectedItems.indexWhere((i) => i.product.id == prod.id);
                              if (existingIdx >= 0) {
                                _selectedItems[existingIdx].quantity++;
                              } else {
                                _selectedItems.add(SelectedInvoiceItem(product: prod));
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

  void _emitInvoice() async {
    if (_selectedClient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor seleccione un cliente.')),
      );
      return;
    }

    if (_selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agregue al menos un producto a la factura.')),
      );
      return;
    }

    if (_currentPosition == null) {
      await _fetchLocation();
    }

    final lat = _currentPosition?.latitude ?? 18.4861;
    final lng = _currentPosition?.longitude ?? -69.9312;

    setState(() {
      _isEmitting = true;
    });

    try {
      final itemsToEmit = _selectedItems.map((item) {
        return InvoiceItemModel(
          productId: item.product.id,
          productName: item.product.name,
          quantity: item.quantity,
          price: item.product.price,
          itbis: item.itbis,
          subtotal: item.subtotal,
          total: item.total,
        );
      }).toList();

      final resultInvoice = await _invoiceService.emitInvoice(
        encfType: _encfType,
        clientRnc: _selectedClient!.rnc,
        clientName: _selectedClient!.name,
        items: itemsToEmit,
        subtotal: _subtotal,
        itbis: _itbis,
        total: _total,
        latitude: lat,
        longitude: lng,
      );

      setState(() {
        _isEmitting = false;
      });

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                Icon(
                  resultInvoice.status == 'Rechazado' ? Icons.error : Icons.check_circle,
                  color: resultInvoice.status == 'Rechazado' ? Colors.red : Colors.green,
                ),
                const SizedBox(width: 8),
                const Text('Respuesta DGII'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tipo e-CF: Tipo $_encfType (${_encfType == '31' ? "Crédito Fiscal" : "Consumo"})'),
                const SizedBox(height: 4),
                Text('e-NCF: ${resultInvoice.encf ?? "Procesando..."}'),
                Text('Cliente: ${resultInvoice.clientName}'),
                Text('Estado DGII: ${resultInvoice.status}', style: const TextStyle(fontWeight: FontWeight.bold)),
                if (resultInvoice.trackId != null) Text('TrackId: ${resultInvoice.trackId}'),
                const SizedBox(height: 8),
                Text('Ubicación GPS: ${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}'),
                const SizedBox(height: 8),
                Text('Total Emitido: RD\$ ${resultInvoice.total.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blueAccent)),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  // Limpiar formulario tras emisión exitosa
                  setState(() {
                    _selectedItems.clear();
                    _selectedClient = null;
                  });
                },
                child: const Text('ACEPTAR'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isEmitting = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al emitir factura: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emitir Factura (e-CF)'),
      ),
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
                    const Text('Tipo de Comprobante Electrónico:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Tipo 31\n(Crédito Fiscal)', style: TextStyle(fontSize: 13)),
                            value: '31',
                            groupValue: _encfType,
                            onChanged: (val) {
                              if (val != null) setState(() => _encfType = val);
                            },
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Tipo 32\n(Consumo)', style: TextStyle(fontSize: 13)),
                            value: '32',
                            groupValue: _encfType,
                            onChanged: (val) {
                              if (val != null) setState(() => _encfType = val);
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
                  _selectedClient != null ? _selectedClient!.name : 'Seleccionar Cliente',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(_selectedClient != null
                    ? 'RNC: ${_selectedClient!.rnc}'
                    : 'Toque para elegir o buscar cliente'),
                trailing: OutlinedButton(
                  onPressed: _selectClient,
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
                    onPressed: _fetchLocation,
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
                const Text('Ítems / Productos:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ElevatedButton.icon(
                  onPressed: _selectProduct,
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
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.product.name,
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                    Text('Precio: RD\$ ${item.product.price.toStringAsFixed(2)} | ITBIS: RD\$ ${item.itbis.toStringAsFixed(2)}'),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                                    onPressed: () {
                                      setState(() {
                                        if (item.quantity > 1) {
                                          item.quantity--;
                                        } else {
                                          _selectedItems.removeAt(idx);
                                        }
                                      });
                                    },
                                  ),
                                  Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline, size: 20),
                                    onPressed: () {
                                      setState(() {
                                        item.quantity++;
                                      });
                                    },
                                  ),
                                ],
                              ),
                              Text('RD\$ ${item.total.toStringAsFixed(2)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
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
                        Text('RD\$ ${_subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 15)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('ITBIS (18%):'),
                        Text('RD\$ ${_itbis.toStringAsFixed(2)}', style: const TextStyle(fontSize: 15)),
                      ],
                    ),
                    const Divider(height: 20, thickness: 1.5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL A PAGAR:',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('RD\$ ${_total.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Botón de emisión
            ElevatedButton.icon(
              onPressed: _isEmitting ? null : _emitInvoice,
              icon: _isEmitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded),
              label: Text(
                _isEmitting ? 'EMITIENDO ANTE DGII...' : 'EMITIR FACTURA ELECTRÓNICA',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
