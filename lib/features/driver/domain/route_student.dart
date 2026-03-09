/// A student assigned to a stop on the driver's route.
class RouteStudent {
  const RouteStudent({
    required this.id,
    required this.name,
    required this.stopId,
    required this.stopName,
    this.boardingStatus = BoardingStatus.pending,
  });

  final String id;
  final String name;
  final String stopId;
  final String stopName;
  final BoardingStatus boardingStatus;
}

enum BoardingStatus {
  /// Not yet picked up.
  pending,

  /// On the bus.
  onboard,

  /// Dropped off.
  dropped,
}
