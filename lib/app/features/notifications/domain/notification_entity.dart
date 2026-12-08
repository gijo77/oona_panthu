import 'package:equatable/equatable.dart';

enum NotificationKind {
  match,
  tournament;

  static NotificationKind fromString(String? s) =>
      s == 'tournament' ? NotificationKind.tournament : NotificationKind.match;
}

/// An in-app notification stored in `users/{uid}/notifications/{id}`
/// (written by Cloud Functions).
class NotificationEntity extends Equatable {
  const NotificationEntity({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    this.route,
    this.read = false,
    this.createdAt,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;

  /// In-app route to open when tapped, e.g. `/match/abc/view`.
  final String? route;
  final bool read;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [id, kind, title, body, route, read, createdAt];
}
