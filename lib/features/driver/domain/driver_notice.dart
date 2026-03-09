/// School notice/message for drivers (e.g. early dismissal, route change).
class DriverNotice {
  const DriverNotice({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
    this.priority = NoticePriority.normal,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime at;
  final NoticePriority priority;
  final bool read;

  DriverNotice copyWith({bool? read}) => DriverNotice(
        id: id,
        title: title,
        body: body,
        at: at,
        priority: priority,
        read: read ?? this.read,
      );
}

enum NoticePriority { low, normal, high, urgent }
