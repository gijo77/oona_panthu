class UserProfileEntity {
  const UserProfileEntity({
    required this.uid,
    required this.playerName,
    required this.mobileNumber,
    required this.location,
    this.avatarUrl,
    this.createdAt,
  });

  final String uid;
  final String playerName;
  final String mobileNumber;
  final String location;
  /// Firebase Storage download URL for the profile photo. Null if not set.
  final String? avatarUrl;
  final DateTime? createdAt;

  UserProfileEntity copyWith({
    String? playerName,
    String? mobileNumber,
    String? location,
    String? avatarUrl,
  }) {
    return UserProfileEntity(
      uid: uid,
      playerName: playerName ?? this.playerName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      location: location ?? this.location,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt,
    );
  }
}
