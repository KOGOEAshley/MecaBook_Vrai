class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String role;
  final List<String> roles;
  final bool emailVerified;
  final bool isActive;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    required this.role,
    required this.roles,
    required this.emailVerified,
    required this.isActive,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    List<String> rolesList = [];
    if (json['roles'] != null) {
      rolesList = List<String>.from(json['roles']);
    } else if (json['role'] != null) {
      rolesList = [json['role']];
    }

    return UserModel(
      id: json['id'] ?? '',
      fullName: json['full_name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      role: json['role'] ?? 'OWNER',
      roles: rolesList,
      emailVerified: json['email_verified'] ?? false,
      isActive: json['is_active'] ?? true,
    );
  }

  bool hasRole(String role) => roles.contains(role);
  bool get isMixed => roles.contains('OWNER') && roles.contains('MECHANIC');
}