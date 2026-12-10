class InvoiceItemModel {
  final String? productId;
  final String productName;
  final int quantity;
  final double price;
  final double itbis;
  final double subtotal;
  final double total;
  final double? taxRate;
  final int bienServicio;

  InvoiceItemModel({
    this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
    required this.itbis,
    required this.subtotal,
    required this.total,
    this.taxRate,
    this.bienServicio = 2,
  });

  factory InvoiceItemModel.fromJson(Map<String, dynamic> json) {
    final qty =
        int.tryParse((json['cantidad'] ?? json['quantity'] ?? 1).toString()) ??
        1;

    final prc =
        double.tryParse((json['precio_unitario'] ?? json['precio'] ?? json['price'] ?? 0).toString()) ??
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
          json['descripcion']?.toString() ?? json['nombre']?.toString() ??
          json['productName']?.toString() ??
          json['producto']?.toString() ??
          'Producto',

      quantity: qty,
      taxRate: double.tryParse(json['tasa_itbis']?.toString() ?? ''),
      bienServicio: int.tryParse(json['bien_servicio']?.toString() ?? '') ?? 2,
      price: prc,
      itbis: itb,
      subtotal: sub,
      total: tot,
    );
  }

  Map<String, dynamic> toJson() {
    if (quantity <= 0) {
      throw ArgumentError('La cantidad debe ser mayor que cero');
    }

    return {if (productId != null && productId!.isNotEmpty) 'producto_id': productId, 'descripcion': productName, 'cantidad': quantity, 'precio_unitario': price, 'tasa_itbis': taxRate ?? (subtotal == 0 ? 0 : (itbis / subtotal * 100).round()), 'bien_servicio': bienServicio};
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
  final String? dgiiMessage;
  final String? dgiiSuggestion;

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
    this.dgiiMessage,
    this.dgiiSuggestion,
  });

  InvoiceModel withStatus(Map<String, dynamic> json) => InvoiceModel(
    id: id, encfType: encfType, encf: json['ncf']?.toString() ?? encf,
    clientRnc: clientRnc, clientName: clientName, items: items,
    subtotal: subtotal, itbis: itbis, total: total,
    latitude: latitude, longitude: longitude,
    status: json['estado_dgii'].toString(),
    trackId: json['track_id']?.toString() ?? trackId,
    pdfUrl: pdfUrl, qrCode: qrCode, createdAt: createdAt,
    isFinal: json['es_final'] == true,
    dgiiMessage: json['mensaje_dgii']?.toString(),
    dgiiSuggestion: json['sugerencia']?.toString(),
  );

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    final receptor = json['receptor'] is Map ? json['receptor'] as Map : {};
    final ubicacion = json['ubicacion'] is Map ? json['ubicacion'] as Map : {};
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

      encf: json['ncf']?.toString() ?? json['encf']?.toString() ?? json['eNCF']?.toString(),

      clientRnc:
          receptor['rnc']?.toString() ?? json['rnc_cliente']?.toString() ??
          json['rnc']?.toString() ??
          json['clientRnc']?.toString() ??
          '',

      clientName:
          receptor['razon_social']?.toString() ?? json['nombre_cliente']?.toString() ??
          json['razon_social']?.toString() ??
          json['clientName']?.toString() ??
          (json['cliente'] is String ? json['cliente'] : ''),

      items: parsedItems,

      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0.0,

      itbis: double.tryParse((json['total_itbis'] ?? json['itbis'])?.toString() ?? '') ?? 0.0,

      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,

      latitude: double.tryParse(
        (ubicacion['latitud'] ?? json['latitud'] ?? json['latitude'] ?? json['lat'] ?? '').toString(),
      ),

      longitude: double.tryParse(
        (ubicacion['longitud'] ?? json['longitud'] ?? json['longitude'] ?? json['lng'] ?? '').toString(),
      ),

      status:
          json['estado_dgii']?.toString() ?? json['estado']?.toString() ??
          json['status']?.toString() ??
          'Pendiente',

      trackId: json['track_id']?.toString() ?? json['trackId']?.toString(),

      pdfUrl:
          json['pdf_url']?.toString() ??
          json['pdfUrl']?.toString() ??
          json['pdf']?.toString(),

      qrCode: json['qr_url']?.toString() ?? json['qr']?.toString() ?? json['qrCode']?.toString(),

      createdAt:
          DateTime.tryParse(
            (json['creado'] ?? json['fecha_emision'] ?? json['created_at'] ?? json['createdAt'] ?? json['fecha'] ?? '')
                .toString(),
          ) ??
          DateTime.now(),

      dgiiMessage: json['mensaje_dgii']?.toString(),
      dgiiSuggestion: json['sugerencia']?.toString(),
      isFinal:
          ['aceptado', 'aceptado_obs', 'rechazado', 'aceptado_condicional', 'aceptado condicional'].contains((json['estado_dgii'] ?? '').toString().toLowerCase()) || json['es_final'] == true ||
          json['es_final'] == 1 ||
          json['es_final']?.toString() == 'true',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'tipo_ecf': encfType,
      'rnc_receptor': clientRnc,
      'razon_social_receptor': clientName,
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
