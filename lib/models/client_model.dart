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
      name: json['name']?.toString() ?? json['nombre']?.toString() ?? json['razon_social']?.toString() ?? '',
      email: json['email']?.toString() ?? json['correo']?.toString(),
      phone: json['phone']?.toString() ?? json['telefono']?.toString(),
      address: json['address']?.toString() ?? json['direccion']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'rnc': rnc,
      'name': name,
      'nombre': name,
      'email': email,
      'phone': phone,
      'address': address,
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
