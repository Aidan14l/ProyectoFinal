class ProductModel {
  final String? id;
  final String code;
  final String name;
  final double price;
  final double itbisRate;
  final String? description;
  final String tipo; // 'bien' | 'servicio'

  ProductModel({
    this.id,
    required this.code,
    required this.name,
    required this.price,
    this.itbisRate = 0.18,
    this.description,
    this.tipo = 'bien',
  });

  double get itbisPercent => itbisRate <= 1.0 ? itbisRate * 100 : itbisRate;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final parsedPrice =
        double.tryParse((json['precio'] ?? json['price'] ?? 0).toString()) ?? 0.0;

    final parsedItbis =
        double.tryParse((json['itbis'] ?? json['tax'] ?? 0.18).toString()) ?? 0.18;

    final rawTipo = (json['tipo'] ?? json['type'] ?? 'bien').toString().toLowerCase();
    final tipo = (rawTipo == 'servicio' || rawTipo == 'service') ? 'servicio' : 'bien';

    return ProductModel(
      id: json['id']?.toString() ?? json['_id']?.toString(),
      code: json['codigo']?.toString() ?? json['code']?.toString() ?? '',
      name: json['nombre']?.toString() ?? json['name']?.toString() ?? '',
      price: parsedPrice,
      itbisRate: parsedItbis > 1.0 ? parsedItbis / 100.0 : parsedItbis,
      description: json['descripcion']?.toString() ?? json['description']?.toString(),
      tipo: tipo,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'codigo': code,
      'nombre': name,
      'precio': price,
      'itbis': itbisRate,
      'descripcion': description,
      'tipo': tipo,
    };
  }

  ProductModel copyWith({
    String? id,
    String? code,
    String? name,
    double? price,
    double? itbisRate,
    String? description,
    String? tipo,
  }) {
    return ProductModel(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      price: price ?? this.price,
      itbisRate: itbisRate ?? this.itbisRate,
      description: description ?? this.description,
      tipo: tipo ?? this.tipo,
    );
  }
}