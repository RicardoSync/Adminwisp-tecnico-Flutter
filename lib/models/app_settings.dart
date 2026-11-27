class AppSettings {
  static const int singletonId = 1;

  final int id;
  final String baseUrl;
  final String securityToken;
  final String subdomain;
  final int technicianUserId;
  final DateTime updatedAt;

  const AppSettings({
    this.id = singletonId,
    required this.baseUrl,
    required this.securityToken,
    required this.subdomain,
    required this.technicianUserId,
    required this.updatedAt,
  });

  Map<String, Object?> toMap() {
    return {
      'id': singletonId,
      'base_url': baseUrl.trim(),
      'security_token': securityToken.trim(),
      'subdomain': subdomain.trim(),
      'technician_user_id': technicianUserId,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory AppSettings.fromMap(Map<String, Object?> map) {
    return AppSettings(
      id: (map['id'] as int?) ?? singletonId,
      baseUrl: (map['base_url'] as String?) ?? '',
      securityToken: (map['security_token'] as String?) ?? '',
      subdomain: (map['subdomain'] as String?) ?? '',
      technicianUserId: (map['technician_user_id'] as int?) ?? 0,
      updatedAt:
          DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  AppSettings copyWith({
    String? baseUrl,
    String? securityToken,
    String? subdomain,
    int? technicianUserId,
    DateTime? updatedAt,
  }) {
    return AppSettings(
      id: singletonId,
      baseUrl: baseUrl ?? this.baseUrl,
      securityToken: securityToken ?? this.securityToken,
      subdomain: subdomain ?? this.subdomain,
      technicianUserId: technicianUserId ?? this.technicianUserId,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

