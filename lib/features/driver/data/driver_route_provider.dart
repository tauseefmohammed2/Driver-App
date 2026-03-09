import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:tracking_app/features/parent/data/demo_trip_provider.dart';
import 'package:tracking_app/features/parent/domain/trip_state.dart';

import '../domain/driver_notice.dart';
import '../domain/route_stop.dart';
import '../domain/route_student.dart';

/// Demo coordinates (aligned with parent demoTripProvider).
const LatLng _demoPickup = LatLng(37.7749, -122.4194);
const LatLng _demoSchool = LatLng(37.7849, -122.4094);

/// Mock route stops for the driver (morning: pickup → school; afternoon: school → dropoff).
final List<RouteStop> _mockStops = [
  RouteStop(
    id: 'stop_1',
    name: 'Oak St & Main',
    address: '123 Oak Street',
    position: _demoPickup,
    order: 1,
    type: StopType.pickup,
  ),
  RouteStop(
    id: 'stop_2',
    name: 'Lincoln School',
    address: '456 School Lane',
    position: _demoSchool,
    order: 2,
    type: StopType.school,
  ),
];

/// Mock students on the route.
final List<RouteStudent> _mockStudents = [
  RouteStudent(
    id: 'stu_1',
    name: 'Emma Johnson',
    stopId: 'stop_1',
    stopName: 'Oak St & Main',
    boardingStatus: BoardingStatus.pending,
  ),
  RouteStudent(
    id: 'stu_2',
    name: 'Liam Williams',
    stopId: 'stop_1',
    stopName: 'Oak St & Main',
    boardingStatus: BoardingStatus.pending,
  ),
];

/// Mock notices for drivers.
final List<DriverNotice> _mockNotices = [
  DriverNotice(
    id: 'n1',
    title: 'Early dismissal tomorrow',
    body: 'School will dismiss at 1:30 PM tomorrow due to staff training. Adjust your afternoon route accordingly.',
    at: DateTime.now().subtract(const Duration(hours: 2)),
    priority: NoticePriority.high,
  ),
  DriverNotice(
    id: 'n2',
    title: 'Route A construction',
    body: 'Main Street between 5th and 7th will be closed next week. Use Oak Avenue as alternate.',
    at: DateTime.now().subtract(const Duration(days: 1)),
    priority: NoticePriority.normal,
  ),
];

/// Provider for driver's static route data (stops, students, notices).
/// Dynamic trip progress (current stop, timers, etc.) lives in [driverTripProvider].
final driverRouteProvider = Provider<DriverRouteData>((ref) {
  final notices = ref.watch(driverNoticesProvider);

  // For now, derive a simple boarding status from the parent demo trip phase so
  // the list tab stays roughly in sync with the parent view. In a real app,
  // this would come from the backend using actual student-level events.
  final tripState = ref.watch(demoTripProvider);
  final trip = tripState.liveTrip;
  final phase = trip?.phase ?? TripPhase.idle;

  // Update student boarding status based on high-level parent trip phase.
  final students = _mockStudents.map((s) {
    BoardingStatus status = s.boardingStatus;
    if (phase == TripPhase.driverEnRouteToPickup ||
        phase == TripPhase.driverWaitingAtPickup) {
      status = BoardingStatus.pending;
    } else if (phase == TripPhase.enRouteToSchool ||
        phase == TripPhase.childAtSchool ||
        phase == TripPhase.returnTripStarted ||
        phase == TripPhase.driverWaitingForPickup) {
      status = BoardingStatus.onboard;
    } else if (phase == TripPhase.childDroppedOff) {
      status = BoardingStatus.dropped;
    }
    return RouteStudent(
      id: s.id,
      name: s.name,
      stopId: s.stopId,
      stopName: s.stopName,
      boardingStatus: status,
    );
  }).toList();

  return DriverRouteData(
    stops: _mockStops,
    students: students,
    notices: notices,
  );
});

class DriverRouteData {
  const DriverRouteData({
    required this.stops,
    required this.students,
    required this.notices,
  });

  final List<RouteStop> stops;
  final List<RouteStudent> students;
  final List<DriverNotice> notices;
}

/// Notifier for marking driver notices as read.
class DriverNoticesNotifier extends Notifier<List<DriverNotice>> {
  @override
  List<DriverNotice> build() => _mockNotices;

  void markRead(String id) {
    state = state
        .map((n) => n.id == id ? n.copyWith(read: true) : n)
        .toList();
  }
}

final driverNoticesProvider =
    NotifierProvider<DriverNoticesNotifier, List<DriverNotice>>(
        DriverNoticesNotifier.new);
