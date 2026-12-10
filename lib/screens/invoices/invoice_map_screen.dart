import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../models/invoice_model.dart';
import 'invoice_detail_screen.dart';

class InvoiceMapScreen extends StatelessWidget {
  final List<InvoiceModel> invoices;

  const InvoiceMapScreen({super.key, required this.invoices});

  /// Validar coordenadas GPS
  bool _hasValidLocation(InvoiceModel invoice) {
    final lat = invoice.latitude;
    final lng = invoice.longitude;

    if (lat == null || lng == null) return false;

    return lat.isFinite &&
        lng.isFinite &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
  }

  /// Color del marcador según estado DGII
  Color _getStatusColor(String status) {
    switch (status.toLowerCase().trim()) {
      case 'aceptado':
      case 'aprobado':
        return Colors.green;

      case 'rechazado':
        return Colors.red;

      case 'pendiente':
      case 'en proceso':
      case 'procesando':
      case 'aceptado condicional':
        return Colors.orange;

      default:
        return Colors.blue;
    }
  }

  /// Mostrar información de la factura
  void _showInvoice(BuildContext context, InvoiceModel invoice) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                invoice.encf ?? 'Tipo ${invoice.encfType}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.blueAccent,
                ),
              ),

              const SizedBox(height: 8),

              Text('Cliente: ${invoice.clientName}'),
              Text('RNC: ${invoice.clientRnc}'),

              Text(
                'Estado: ${invoice.status}',
                style: TextStyle(
                  color: _getStatusColor(invoice.status),
                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(
                'Total: RD\$ ${invoice.total.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              Text(
                'GPS: ${invoice.latitude!.toStringAsFixed(5)}, '
                '${invoice.longitude!.toStringAsFixed(5)}',
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InvoiceDetailScreen(invoice: invoice),
                      ),
                    );
                  },
                  child: const Text('VER DETALLE COMPLETO'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final validInvoices = invoices.where(_hasValidLocation).toList();

    if (validInvoices.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mapa de Facturas')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'No hay facturas con coordenadas GPS válidas.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
          ),
        ),
      );
    }

    final points = validInvoices.map((invoice) {
      return LatLng(invoice.latitude!, invoice.longitude!);
    }).toList();

    final hasDifferentLocations = points.any(
      (point) =>
          point.latitude != points.first.latitude ||
          point.longitude != points.first.longitude,
    );

    return Scaffold(
      appBar: AppBar(title: Text('Mapa de Facturas (${validInvoices.length})')),
      bottomNavigationBar: const SafeArea(child: Padding(padding: EdgeInsets.all(8), child: Text('El mapa base requiere internet. Las ubicaciones guardadas permanecen disponibles.', textAlign: TextAlign.center))),

      body: FlutterMap(
        options: MapOptions(
          initialCenter: points.first,
          initialZoom: 14,

          initialCameraFit: hasDifferentLocations
              ? CameraFit.bounds(
                  bounds: LatLngBounds.fromPoints(points),
                  padding: const EdgeInsets.all(50),
                  maxZoom: 15,
                )
              : null,
        ),

        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.proyectofinal',
          ),

          MarkerLayer(
            markers: validInvoices.map((invoice) {
              return Marker(
                point: LatLng(invoice.latitude!, invoice.longitude!),
                width: 50,
                height: 50,
                child: GestureDetector(
                  onTap: () => _showInvoice(context, invoice),
                  child: Icon(
                    Icons.location_on,
                    color: _getStatusColor(invoice.status),
                    size: 40,
                  ),
                ),
              );
            }).toList(),
          ),

          RichAttributionWidget(
            attributions: [
              TextSourceAttribution('© OpenStreetMap contributors'),
            ],
          ),
        ],
      ),
    );
  }
}
