/// A past ride for the Ride History tab.
class RideHistoryItem {
  const RideHistoryItem({
    required this.id,
    required this.date,
    required this.driverName,
    required this.type,
    required this.pickupTime,
    required this.dropoffTime,
    this.status = RideStatus.completed,
  });

  final String id;
  final DateTime date;
  final String driverName;
  final RideType type;
  final String pickupTime;
  final String dropoffTime;
  final RideStatus status;
}

enum RideType { morning, afternoon }

enum RideStatus { completed, cancelled }
