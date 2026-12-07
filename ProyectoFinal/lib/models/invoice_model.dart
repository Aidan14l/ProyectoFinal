class InvoiceItemModel {
  final String? productId;
  final String productName;
  final int quantity;
  final double price;
  final double itbis;
  final double subtotal;
  final double total;

  InvoiceItemModel({
    this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
    required this.itbis,
    required this.subtotal,
    required this.total,
  });

  factory InvoiceItemModel.fromJson(Map<String, dynamic> json) {
    final qty = int.tryParse(json['quantity']?.toString() ?? json['cantidad']?.toString() ?? '1') ?? 1;
    final prc = double.tryParse(json['price']?.toString() ?? json['precio']?.toString() ?? '0.0') ?? 0.0;
    final sub = double.tryParse(json['subtotal']?.toString() ?? '0.0') ?? (qty * prc);
    final itb = double.tryParse(json['itbis']?.toString() ?? '0.0') ?? (sub * 0.18);
    final tot = double.tryParse(json['total']?.toString() ?? '0.0') ?? (sub + itb);

    return InvoiceItemModel(
      productId: json['productId']?.toString() ?? json['product_id']?.toString(),
      productName: json['productName']?.toString() ?? json['nombre']?.toString() ?? json['producto']?.toString() ?? 'Producto',
      quantity: qty,
      price: prc,
      itbis: itb,
      subtotal: sub,
      total: tot,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (productId != null) 'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'price': price,
      'itbis': itbis,
      'subtotal': subtotal,
      'total': total,
    };
  }
}

class InvoiceModel {
  final String? id;
  final String encfType; // '31' (Crédito Fiscal) o '32' (Consumo)
  final String? encf;     // e-NCF generado por DGII (ej. E310000000001)
  final String clientRnc;
  final String clientName;
  final List<InvoiceItemModel> items;
  final double subtotal;
  final double itbis;
  final double total;
  final double? latitude;
  final double? longitude;
  final String status;   // 'Aceptado', 'Rechazado', 'Pendiente', 'En Proceso'
  final String? trackId; // ID de seguimiento de DGII
  final String? pdfUrl;
  final String? qrCode;
  final DateTime createdAt;

  InvoiceModel({
    this.id,
    required this.encfType,
    this.encf,
    required this.clientRnc,
    required this.clientName,
    required this.items,
    required this.subtotal,
    required this.itbis,
    required this.total,
    this.latitude,
    this.longitude,
    required this.status,
    this.trackId,
    this.pdfUrl,
    this.qrCode,
    required this.createdAt,
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    List rawItems = [];
    if (json['items'] is List) {
      rawItems = json['items'];
    } else if (json['items_detail'] is List) {
      rawItems = json['items_detail'];
    }

    final parsedItems = rawItems
        .map((item) => InvoiceItemModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    return InvoiceModel(
      id: json['id']?.toString() ?? json['_id']?.toString(),
      encfType: json['encfType']?.toString() ?? json['tipo']?.toString() ?? '31',
      encf: json['encf']?.toString() ?? json['eNCF']?.toString(),
      clientRnc: json['clientRnc']?.toString() ?? json['rnc_cliente']?.toString() ?? json['rnc']?.toString() ?? '',
      clientName: json['clientName']?.toString() ?? json['nombre_cliente']?.toString() ?? json['cliente']?.toString() ?? '',
      items: parsedItems,
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '0.0') ?? 0.0,
      itbis: double.tryParse(json['itbis']?.toString() ?? '0.0') ?? 0.0,
      total: double.tryParse(json['total']?.toString() ?? '0.0') ?? 0.0,
      latitude: double.tryParse(json['latitude']?.toString() ?? json['lat']?.toString() ?? ''),
      longitude: double.tryParse(json['longitude']?.toString() ?? json['lng']?.toString() ?? ''),
      status: json['status']?.toString() ?? json['estado']?.toString() ?? 'Pendiente',
      trackId: json['trackId']?.toString() ?? json['track_id']?.toString(),
      pdfUrl: json['pdfUrl']?.toString() ?? json['pdf_url']?.toString() ?? json['pdf']?.toString(),
      qrCode: json['qrCode']?.toString() ?? json['qr']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : (json['fecha'] != null ? DateTime.tryParse(json['fecha'].toString()) ?? DateTime.now() : DateTime.now()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'encfType': encfType,
      'tipo': encfType,
      'clientRnc': clientRnc,
      'rnc': clientRnc,
      'clientName': clientName,
      'items': items.map((e) => e.toJson()).toList(),
      'subtotal': subtotal,
      'itbis': itbis,
      'total': total,
      if (latitude != null) 'latitude': latitude,
      if (latitude != null) 'lat': latitude,
      if (longitude != null) 'longitude': longitude,
      if (longitude != null) 'lng': longitude,
      'status': status,
      if (trackId != null) 'trackId': trackId,
    };
  }
}
