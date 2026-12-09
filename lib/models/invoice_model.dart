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
    final qty =
        int.tryParse((json['cantidad'] ?? json['quantity'] ?? 1).toString()) ??
        1;

    final prc =
        double.tryParse((json['precio'] ?? json['price'] ?? 0).toString()) ??
        0.0;

    final sub =
        double.tryParse(json['subtotal']?.toString() ?? '') ?? (qty * prc);

    final itb = double.tryParse(json['itbis']?.toString() ?? '') ?? 0.0;

    final tot = double.tryParse(json['total']?.toString() ?? '') ?? (sub + itb);

    return InvoiceItemModel(
      productId:
          json['producto_id']?.toString() ??
          json['product_id']?.toString() ??
          json['productId']?.toString(),

      productName:
          json['nombre']?.toString() ??
          json['productName']?.toString() ??
          json['producto']?.toString() ??
          'Producto',

      quantity: qty,
      price: prc,
      itbis: itb,
      subtotal: sub,
      total: tot,
    );
  }

  Map<String, dynamic> toJson() {
    if (productId == null || productId!.isEmpty) {
      throw ArgumentError('El producto debe tener un ID');
    }

    if (quantity <= 0) {
      throw ArgumentError('La cantidad debe ser mayor que cero');
    }

    return {'producto_id': productId, 'cantidad': quantity};
  }
}

class InvoiceModel {
  final String? id;
  final String encfType;
  final String? encf;
  final String clientRnc;
  final String clientName;
  final List<InvoiceItemModel> items;
  final double subtotal;
  final double itbis;
  final double total;
  final double? latitude;
  final double? longitude;
  final String status;
  final String? trackId;
  final String? pdfUrl;
  final String? qrCode;
  final DateTime createdAt;
  final bool isFinal;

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
    this.isFinal = false,
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    List rawItems = [];

    if (json['items'] is List) {
      rawItems = json['items'];
    } else if (json['items_detail'] is List) {
      rawItems = json['items_detail'];
    }

    final parsedItems = rawItems
        .map(
          (item) => InvoiceItemModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();

    return InvoiceModel(
      id: json['id']?.toString() ?? json['_id']?.toString(),

      encfType:
          json['tipo_ecf']?.toString() ??
          json['encfType']?.toString() ??
          json['tipo']?.toString() ??
          '',

      encf: json['encf']?.toString() ?? json['eNCF']?.toString(),

      clientRnc:
          json['rnc_cliente']?.toString() ??
          json['rnc']?.toString() ??
          json['clientRnc']?.toString() ??
          '',

      clientName:
          json['nombre_cliente']?.toString() ??
          json['razon_social']?.toString() ??
          json['clientName']?.toString() ??
          (json['cliente'] is String ? json['cliente'] : ''),

      items: parsedItems,

      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0.0,

      itbis: double.tryParse(json['itbis']?.toString() ?? '') ?? 0.0,

      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,

      latitude: double.tryParse(
        (json['latitud'] ?? json['latitude'] ?? json['lat'] ?? '').toString(),
      ),

      longitude: double.tryParse(
        (json['longitud'] ?? json['longitude'] ?? json['lng'] ?? '').toString(),
      ),

      status:
          json['estado']?.toString() ??
          json['status']?.toString() ??
          'Pendiente',

      trackId: json['track_id']?.toString() ?? json['trackId']?.toString(),

      pdfUrl:
          json['pdf_url']?.toString() ??
          json['pdfUrl']?.toString() ??
          json['pdf']?.toString(),

      qrCode: json['qr']?.toString() ?? json['qrCode']?.toString(),

      createdAt:
          DateTime.tryParse(
            (json['created_at'] ?? json['createdAt'] ?? json['fecha'] ?? '')
                .toString(),
          ) ??
          DateTime.now(),

      isFinal:
          json['es_final'] == true ||
          json['es_final'] == 1 ||
          json['es_final']?.toString() == 'true',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'tipo_ecf': encfType,
      'rnc': clientRnc,
      'razon_social': clientName,
      'items': items.map((e) => e.toJson()).toList(),
      'subtotal': subtotal,
      'itbis': itbis,
      'total': total,
      if (latitude != null) 'latitud': latitude,
      if (longitude != null) 'longitud': longitude,
      'estado': status,
      'es_final': isFinal,
      if (trackId != null) 'track_id': trackId,
    };
  }
}
