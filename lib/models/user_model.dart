class UserModel {
  final int? id;
  final String fullName;
  final String email;
  final String passwordHash;
  final String salt;
  final String createdAt;

  UserModel({
    this.id,
    required this.fullName,
    required this.email,
    required this.passwordHash,
    required this.salt,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'full_name': fullName,
      'email': email,
      'password_hash': passwordHash,
      'salt': salt,
      'created_at': createdAt,
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      fullName: map['full_name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      passwordHash: map['password_hash'] as String? ?? '',
      salt: map['salt'] as String? ?? '',
      createdAt: map['created_at'] as String? ?? '',
    );
  }

  UserModel copyWith({
    int? id,
    String? fullName,
    String? email,
    String? passwordHash,
    String? salt,
    String? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      salt: salt ?? this.salt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

