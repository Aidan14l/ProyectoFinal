class UserModel {
  final String? id;
  final String name;
  final String email;
  final String? profileImage;
  final String? token;
  final bool mustChangePassword;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    this.profileImage,
    this.token,
    this.mustChangePassword = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? json['_id']?.toString(),
      name: json['name']?.toString() ?? json['nombre']?.toString() ?? '',
      email: json['email']?.toString() ?? json['correo']?.toString() ?? '',
      profileImage: json['foto_url']?.toString() ?? json['profileImage']?.toString() ?? json['foto']?.toString(),
      token: json['token']?.toString(),
      mustChangePassword: json['mustChangePassword'] == true || json['force_change'] == true || json['debe_cambiar_clave'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'profileImage': profileImage,
      'token': token,
      'mustChangePassword': mustChangePassword,
    };
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? profileImage,
    String? token,
    bool? mustChangePassword,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      profileImage: profileImage ?? this.profileImage,
      token: token ?? this.token,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }
}
