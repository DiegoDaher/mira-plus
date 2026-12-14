/// What a notice is about (requirement 16).
enum NotificationType { release, event, reservation }

/// One aviso from GET /notifications.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.link,
    required this.createdAt,
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
    id: json['id'] as int,
    type: NotificationType.values.firstWhere(
      (t) => t.name == json['type'],
      orElse: () => NotificationType.event,
    ),
    title: json['title'] as String,
    body: json['body'] as String? ?? '',
    link: json['link'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    readAt: json['readAt'] == null ? null : DateTime.parse(json['readAt'] as String).toLocal(),
  );

  final int id;
  final NotificationType type;
  final String title;
  final String body;

  /// App route to open when tapped, e.g. /eventos/3.
  final String? link;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isRead => readAt != null;

  AppNotification markedRead(DateTime at) => AppNotification(
    id: id,
    type: type,
    title: title,
    body: body,
    link: link,
    createdAt: createdAt,
    readAt: readAt ?? at,
  );
}
