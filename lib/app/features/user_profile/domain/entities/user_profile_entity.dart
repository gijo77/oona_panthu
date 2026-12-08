/// Hitting style of a player. Used for Best Hand / Best Leg Hitter awards.
enum PlayerRole {
  allRounder,
  hand,
  leg;

  static PlayerRole fromString(String? s) {
    for (final r in PlayerRole.values) {
      if (r.name == s) return r;
    }
    return PlayerRole.allRounder;
  }
}

class UserProfileEntity {
  const UserProfileEntity({
    required this.uid,
    required this.playerName,
    required this.mobileNumber,
    required this.location,
    this.avatarUrl,
    this.createdAt,
    this.role = PlayerRole.allRounder,
  });

  final String uid;
  final String playerName;
  final String mobileNumber;
  final String location;
  /// Firebase Storage download URL for the profile photo. Null if not set.
  final String? avatarUrl;
  final DateTime? createdAt;
  final PlayerRole role;

  UserProfileEntity copyWith({
    String? playerName,
    String? mobileNumber,
    String? location,
    String? avatarUrl,
    PlayerRole? role,
  }) {
    return UserProfileEntity(
      uid: uid,
      playerName: playerName ?? this.playerName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      location: location ?? this.location,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt,
      role: role ?? this.role,
    );
  }
}
