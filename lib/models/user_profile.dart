class UserProfile {
  final int id;
  final String email;
  final String? name;
  final String? nim;
  final String? prodi;
  final int? angkatan;
  final String? phone;
  final String? photoUrl;
  final String role;
  final DateTime? lastLoginAt;

  const UserProfile({
    required this.id,
    required this.email,
    this.name,
    this.nim,
    this.prodi,
    this.angkatan,
    this.phone,
    this.photoUrl,
    required this.role,
    this.lastLoginAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] is int
          ? json['id'] as int
          : int.parse(json['id'].toString()),
      email: json['email'] as String,
      name: json['name'] as String?,
      nim: json['nim'] as String?,
      prodi: json['prodi'] as String?,
      angkatan: json['angkatan'] is int
          ? json['angkatan'] as int
          : (json['angkatan'] == null
                ? null
                : int.tryParse(json['angkatan'].toString())),
      phone: json['phone'] as String?,
      photoUrl: json['photo_url'] as String?,
      role: json['role'] as String? ?? 'mahasiswa',
      lastLoginAt: json['last_login_at'] == null
          ? null
          : DateTime.parse(json['last_login_at'] as String),
    );
  }

  bool get isComplete =>
      nim != null &&
      nim!.trim().isNotEmpty &&
      prodi != null &&
      prodi!.trim().isNotEmpty;

  String get displayName => name?.trim().isNotEmpty == true ? name! : email;
}
