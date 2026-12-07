class ProductModel {
  final String? id;
  final String code;
  final String name;
  final double price;
  final double itbisRate; // e.g. 0.18
  final String? description;

  ProductModel({
    this.id,
    required this.code,
    required this.name,
    required this.price,
    this.itbisRate = 0.18,
    this.description,
  });

  /// Retorna el porcentaje de ITBIS como entero o decimal (ej. 18.0)
  double get itbisPercent => itbisRate <= 1.0 ? itbisRate * 100 : itbisRate;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    double parsedPrice = 0.0;
    if (json['price'] != null) {
      parsedPrice = double.tryParse(json['price'].toString()) ?? 0.0;
    } else if (json['precio'] != null) {
      parsedPrice = double.tryParse(json['precio'].toString()) ?? 0.0;
    }

    double parsedItbis = 0.18;
    if (json['itbis'] != null) {
      final val = double.tryParse(json['itbis'].toString()) ?? 0.18;
      parsedItbis = val > 1.0 ? val / 100.0 : val;
    } else if (json['tax'] != null) {
      final val = double.tryParse(json['tax'].toString()) ?? 0.18;
      parsedItbis = val > 1.0 ? val / 100.0 : val;
    }

    return ProductModel(
      id: json['id']?.toString() ?? json['_id']?.toString(),
      code: json['code']?.toString() ?? json['codigo']?.toString() ?? '',
      name: json['name']?.toString() ?? json['nombre']?.toString() ?? '',
      price: parsedPrice,
      itbisRate: parsedItbis,
      description: json['description']?.toString() ?? json['descripcion']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'codigo': code,
      'name': name,
      'nombre': name,
      'price': price,
      'precio': price,
      'itbis': itbisRate,
      'description': description,
    };
  }

  ProductModel copyWith({
    String? id,
    String? code,
    String? name,
    double? price,
    double? itbisRate,
    String? description,
  }) {
    return ProductModel(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      price: price ?? this.price,
      itbisRate: itbisRate ?? this.itbisRate,
      description: description ?? this.description,
    );
  }
}
