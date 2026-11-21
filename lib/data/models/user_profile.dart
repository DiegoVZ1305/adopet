class UserProfile {
  final String id;
  final String? fullName;
  final String? avatarUrl;
  final String role;
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    this.fullName,
    this.avatarUrl,
    required this.role,
    required this.createdAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id:        json['id'] as String,
        fullName:  json['full_name'] as String?,
        avatarUrl: json['avatar_url'] as String?,
        role:      json['role'] as String? ?? 'adoptante',
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  UserProfile copyWith({
    String? fullName,
    String? avatarUrl,
    String? role,
  }) =>
      UserProfile(
        id:        id,
        fullName:  fullName ?? this.fullName,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        role:      role ?? this.role,
        createdAt: createdAt,
      );

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.id == id &&
      other.role == role &&
      other.fullName == fullName &&
      other.avatarUrl == avatarUrl;

  @override
  int get hashCode => Object.hash(id, role, fullName, avatarUrl);

  bool get isAdoptante    => role == 'adoptante';
  bool get isShelter      => role == 'refugio';
  bool get isAdmin        => role == 'admin';
  bool get canManagePets  => isShelter || isAdmin;
}
