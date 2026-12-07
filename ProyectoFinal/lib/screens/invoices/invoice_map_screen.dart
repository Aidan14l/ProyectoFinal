import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/invoice_model.dart';
import 'invoice_detail_screen.dart';

class InvoiceMapScreen extends StatelessWidget {
  final List<InvoiceModel> invoices;

  const InvoiceMapScreen({super.key, required this.invoices});

  @override
  Widget build(BuildContext context) {
    // Filtrar facturas que tengan coordenadas GPS válidas
    final validInvoices = invoices.where((inv) => inv.latitude != null && inv.longitude != null).toList();

    final defaultCenter = validInvoices.isNotEmpty
        ? LatLng(validInvoices.first.latitude!, validInvoices.first.longitude!)
        : const LatLng(18.4861, -69.9312); // Santo Domingo por defecto

    return Scaffold(
      appBar: AppBar(
        title: Text('Mapa de Facturas (${validInvoices.length})'),
      ),
      body: validInvoices.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  'No hay facturas con coordenadas GPS para mostrar en el mapa.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
              ),
            )
          : FlutterMap(
              options: MapOptions(
                initialCenter: defaultCenter,
                initialZoom: 12.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.proyectofinal',
                ),
                MarkerLayer(
                  markers: validInvoices.map((inv) {
                    return Marker(
                      point: LatLng(inv.latitude!, inv.longitude!),
                      width: 50,
                      height: 50,
                      child: GestureDetector(
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            builder: (ctx) => Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    inv.encf ?? 'Tipo ${inv.encfType}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: Colors.blueAccent,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text('Cliente: ${inv.clientName}'),
                                  Text('RNC: ${inv.clientRnc}'),
                                  Text('Estado: ${inv.status}'),
                                  Text('Total: RD\$ ${inv.total.toStringAsFixed(2)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => InvoiceDetailScreen(invoice: inv),
                                          ),
                                        );
                                      },
                                      child: const Text('VER DETALLE COMPLETO'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.redAccent,
                          size: 40,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
    );
  }
}
