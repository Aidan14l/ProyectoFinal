class ClientModel {
  final String? id;
  final String rnc;
  final String name;
  final String? email;
  final String? phone;
  final String? address;

  ClientModel({
    this.id,
    required this.rnc,
    required this.name,
    this.email,
    this.phone,
    this.address,
  });

  factory ClientModel.fromJson(Map<String, dynamic> json) {
    return ClientModel(
      id: json['id']?.toString() ?? json['_id']?.toString(),
      rnc: json['rnc']?.toString() ?? json['cedula']?.toString() ?? '',
      name:
          json['nombre']?.toString() ??
          json['razon_social']?.toString() ??
          json['name']?.toString() ??
          '',
      email: json['email']?.toString() ?? json['correo']?.toString(),
      phone: json['telefono']?.toString() ?? json['phone']?.toString(),
      address: json['direccion']?.toString() ?? json['address']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rnc': rnc,
      'nombre': name,
      'email': email,
      'telefono': phone,
      'direccion': address,
    };
  }

  ClientModel copyWith({
    String? id,
    String? rnc,
    String? name,
    String? email,
    String? phone,
    String? address,
  }) {
    return ClientModel(
      id: id ?? this.id,
      rnc: rnc ?? this.rnc,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
    );
  }
}
