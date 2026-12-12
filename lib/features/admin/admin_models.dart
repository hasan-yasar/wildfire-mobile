/// Backend: UserResponse (GET /api/users)
class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.enabled,
    required this.createdAt,
  });

  final int id;
  final String username;
  final String? firstName; // 15. adımdan önceki kullanıcılarda null
  final String? lastName;
  final String role; // "ADMIN" / "OPERATOR"
  final bool enabled;
  final DateTime createdAt;

  bool get isAdmin => role == 'ADMIN';

  String get displayName {
    final full = [firstName, lastName].whereType<String>().join(' ').trim();
    return full.isEmpty ? username : full;
  }

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as int,
        username: json['username'] as String,
        firstName: json['firstName'] as String?,
        lastName: json['lastName'] as String?,
        role: json['role'] as String,
        enabled: json['enabled'] as bool,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      );
}

/// Backend: InviteStatus
enum InviteStatus { active, used, expired, revoked }

/// Backend: InviteResponse (GET /api/invites). Tam kod yok, sadece son 4 karakteri.
class Invite {
  const Invite({
    required this.id,
    required this.codeHint,
    required this.role,
    required this.status,
    required this.createdBy,
    required this.createdAt,
    required this.expiresAt,
    required this.usedBy,
  });

  final int id;
  final String codeHint;
  final String role;
  final InviteStatus status;
  final String createdBy;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String? usedBy;

  factory Invite.fromJson(Map<String, dynamic> json) => Invite(
        id: json['id'] as int,
        codeHint: json['codeHint'] as String,
        role: json['role'] as String,
        status: InviteStatus.values.byName((json['status'] as String).toLowerCase()),
        createdBy: json['createdBy'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
        expiresAt: DateTime.parse(json['expiresAt'] as String).toLocal(),
        usedBy: json['usedBy'] as String?,
      );
}

/// Yeni oluşturulan kod: TAM kod sadece bu cevapta var (bir daha gösterilemez)
class CreatedInvite {
  const CreatedInvite({required this.code, required this.role, required this.expiresAt});

  final String code; // "K7QM-2XPA"
  final String role;
  final DateTime expiresAt;

  factory CreatedInvite.fromJson(Map<String, dynamic> json) => CreatedInvite(
        code: json['code'] as String,
        role: json['role'] as String,
        expiresAt: DateTime.parse(json['expiresAt'] as String).toLocal(),
      );

  @override
  String toString() => 'CreatedInvite(role: $role, code: ***)'; // kod log'a düşmesin
}
