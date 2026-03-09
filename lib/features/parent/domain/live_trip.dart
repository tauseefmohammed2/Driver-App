import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'driver.dart';
import 'trip_state.dart';

/// Active trip the parent is tracking (driver location, ETA, phase).
class LiveTrip {
  const LiveTrip({
    required this.driver,
    required this.driverPosition,
    required this.etaMinutes,
    required this.phase,
    required this.pickupPosition,
    required this.schoolPosition,
    this.childName = 'My Child',
  });

  final DriverInfo driver;
  final LatLng driverPosition;
  final int etaMinutes;
  final TripPhase phase;
  final LatLng pickupPosition;
  final LatLng schoolPosition;
  final String childName;
}
