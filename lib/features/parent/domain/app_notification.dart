/// In-app notification for demo (e.g. "Driver 10 min away", "Waiting at stop").
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime at;
  final bool read;

  AppNotification copyWith({bool? read}) =>
      AppNotification(id: id, title: title, body: body, at: at, read: read ?? this.read);
}
