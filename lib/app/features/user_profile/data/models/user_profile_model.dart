import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/user_profile_entity.dart';

class UserProfileModel {
  const UserProfileModel({
    required this.uid,
    required this.playerName,
    required this.mobileNumber,
    required this.location,
    this.avatarUrl,
    this.createdAt,
    this.role = 'allRounder',
  });

  final String uid;
  final String playerName;
  final String mobileNumber;
  final String location;
  final String? avatarUrl;
  final DateTime? createdAt;
  final String role;

  factory UserProfileModel.fromJson(String uid, Map<String, dynamic> json) {
    return UserProfileModel(
      uid: uid,
      playerName: (json['playerName'] as String?) ?? '',
      mobileNumber: (json['mobileNumber'] as String?) ?? '',
      location: (json['location'] as String?) ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
      role: (json['role'] as String?) ?? 'allRounder',
    );
  }

  Map<String, dynamic> toJson() => {
        'playerName': playerName,
        'mobileNumber': mobileNumber,
        'location': location,
        if (avatarUrl != null) 'avatarUrl': avatarUrl,
        'role': role,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };

  factory UserProfileModel.fromEntity(UserProfileEntity e) =>
      UserProfileModel(
        uid: e.uid,
        playerName: e.playerName,
        mobileNumber: e.mobileNumber,
        location: e.location,
        avatarUrl: e.avatarUrl,
        createdAt: e.createdAt,
        role: e.role.name,
      );

  UserProfileEntity toEntity() => UserProfileEntity(
        uid: uid,
        playerName: playerName,
        mobileNumber: mobileNumber,
        location: location,
        avatarUrl: avatarUrl,
        createdAt: createdAt,
        role: PlayerRole.fromString(role),
      );
}
