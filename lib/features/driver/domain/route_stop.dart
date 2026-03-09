import 'package:google_maps_flutter/google_maps_flutter.dart';

/// A stop on the driver's route (pickup/drop-off location).
class RouteStop {
  const RouteStop({
    required this.id,
    required this.name,
    required this.address,
    required this.position,
    required this.order,
    this.type = StopType.pickup,
  });

  final String id;
  final String name;
  final String address;
  final LatLng position;
  final int order;
  final StopType type;
}

enum StopType { pickup, school, dropoff }
