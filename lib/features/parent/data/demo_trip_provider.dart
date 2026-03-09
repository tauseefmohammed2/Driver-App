import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/notification_service.dart';
import '../domain/app_notification.dart';
import '../domain/driver.dart';
import '../domain/live_trip.dart';
import '../domain/ride_history_item.dart';
import '../domain/trip_state.dart';

/// Demo coordinates (generic area). Pickup → School → Pickup for afternoon.
const LatLng _demoPickup = LatLng(37.7749, -122.4194);
const LatLng _demoSchool = LatLng(37.7849, -122.4094);

final _demoDriver = DriverInfo(
  id: 'driver_1',
  name: 'James Wilson',
  photoUrl: null, // use placeholder
  phoneNumber: '+1 (555) 123-4567',
  rating: 4.8,
  yearsExperience: 12,
  routeName: 'Route 7 — Oak St to Lincoln School',
  vehicleInfo: VehicleInfo(
    make: 'Blue Bird',
    model: 'Vision',
    color: 'Yellow',
    plateNumber: 'SCHL 789',
  ),
);

/// Interpolate between two points; t in [0, 1].
LatLng _lerp(LatLng a, LatLng b, double t) {
  return LatLng(
    a.latitude + (b.latitude - a.latitude) * t,
    a.longitude + (b.longitude - a.longitude) * t,
  );
}

class DemoTripState {
  const DemoTripState({
    this.liveTrip,
    this.notifications = const [],
    this.rideHistory = const [],
  });

  final LiveTrip? liveTrip;
  final List<AppNotification> notifications;
  final List<RideHistoryItem> rideHistory;

  DemoTripState copyWith({
    LiveTrip? liveTrip,
    List<AppNotification>? notifications,
    List<RideHistoryItem>? rideHistory,
  }) {
    return DemoTripState(
      liveTrip: liveTrip ?? this.liveTrip,
      notifications: notifications ?? this.notifications,
      rideHistory: rideHistory ?? this.rideHistory,
    );
  }
}

class DemoTripNotifier extends Notifier<DemoTripState> {
  static const int notifyMinutesBefore = 10;
  Timer? _simulationTimer;

  @override
  DemoTripState build() {
    ref.onDispose(() => _simulationTimer?.cancel());
    return DemoTripState(
      rideHistory: _mockRideHistory,
    );
  }

  static final List<RideHistoryItem> _mockRideHistory = [
    RideHistoryItem(
      id: 'r1',
      date: DateTime.now().subtract(const Duration(days: 1)),
      driverName: 'James Wilson',
      type: RideType.morning,
      pickupTime: '7:42 AM',
      dropoffTime: '8:15 AM',
    ),
    RideHistoryItem(
      id: 'r2',
      date: DateTime.now().subtract(const Duration(days: 1)),
      driverName: 'James Wilson',
      type: RideType.afternoon,
      pickupTime: '3:20 PM',
      dropoffTime: '3:55 PM',
    ),
    RideHistoryItem(
      id: 'r3',
      date: DateTime.now().subtract(const Duration(days: 2)),
      driverName: 'James Wilson',
      type: RideType.morning,
      pickupTime: '7:38 AM',
      dropoffTime: '8:12 AM',
    ),
  ];

  void _addNotification(String title, String body) {
    final n = AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      body: body,
      at: DateTime.now(),
    );
    state = state.copyWith(
      notifications: [n, ...state.notifications],
    );
    // Note: we intentionally do NOT fire a system-level notification here so
    // drivers are not spammed with parent-facing alerts. Parents see these
    // inside the app's Notifications tab only.
    // If needed later, platform notifications can be reintroduced behind
    // a role-aware flag.
  }

  void markNotificationRead(String id) {
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.id == id ? n.copyWith(read: true) : n)
          .toList(),
    );
  }

  /// Start a demo trip from "driver en route to pickup".
  void startDemoTrip() {
    _simulationTimer?.cancel();
    _addNotification(
      'Driver on the way',
      '${_demoDriver.name} is on the way to your pickup. ETA ~12 min.',
    );
    state = state.copyWith(
      liveTrip: LiveTrip(
        driver: _demoDriver,
        driverPosition: _lerp(_demoSchool, _demoPickup, 0.7), // 70% from school to pickup
        etaMinutes: 12,
        phase: TripPhase.driverEnRouteToPickup,
        pickupPosition: _demoPickup,
        schoolPosition: _demoSchool,
      ),
    );
    _startSimulation();
  }

  void _startSimulation() {
    _simulationTimer?.cancel();
    // Optional: animate driver position every 2s for visual demo (small movement)
    _simulationTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      final trip = state.liveTrip;
      if (trip == null) return;
      // Tiny movement for "live" feel (optional)
      final delta = 0.0001;
      state = state.copyWith(
        liveTrip: LiveTrip(
          driver: trip.driver,
          driverPosition: LatLng(
            trip.driverPosition.latitude + delta,
            trip.driverPosition.longitude,
          ),
          etaMinutes: trip.etaMinutes > 0 ? trip.etaMinutes - 1 : 0,
          phase: trip.phase,
          pickupPosition: trip.pickupPosition,
          schoolPosition: trip.schoolPosition,
          childName: trip.childName,
        ),
      );
    });
  }

  /// Advance to the next phase (for demo control). Call from "Next step" FAB.
  void advancePhase() {
    final trip = state.liveTrip;
    if (trip == null) return;

    _simulationTimer?.cancel();

    switch (trip.phase) {
      case TripPhase.idle:
        startDemoTrip();
        return;
      case TripPhase.driverEnRouteToPickup:
        _addNotification(
          'Driver arriving soon',
          '${_demoDriver.name} is about ${notifyMinutesBefore} min away.',
        );
        state = state.copyWith(
          liveTrip: trip.copyWith(
            phase: TripPhase.driverWaitingAtPickup,
            driverPosition: trip.pickupPosition,
            etaMinutes: 0,
          ),
        );
        _addNotification(
          'Driver at pickup',
          '${_demoDriver.name} is waiting at your stop. Please bring your child to the bus.',
        );
        break;
      case TripPhase.driverWaitingAtPickup:
        // After parent + driver confirm (handled in UI), we move to enRouteToSchool
        state = state.copyWith(
          liveTrip: trip.copyWith(
            phase: TripPhase.enRouteToSchool,
            driverPosition: _lerp(trip.pickupPosition, trip.schoolPosition, 0.3),
            etaMinutes: 18,
          ),
        );
        _addNotification(
          'Child picked up',
          'Your child has boarded the bus. Tracking route to school.',
        );
        _startSimulation();
        break;
      case TripPhase.enRouteToSchool:
        state = state.copyWith(
          liveTrip: trip.copyWith(
            phase: TripPhase.childAtSchool,
            driverPosition: trip.schoolPosition,
            etaMinutes: 0,
          ),
        );
        _addNotification(
          'Child at school',
          'Your child has arrived at school safely.',
        );
        break;
      case TripPhase.childAtSchool:
        state = state.copyWith(
          liveTrip: trip.copyWith(
            phase: TripPhase.returnTripStarted,
            driverPosition: _lerp(trip.schoolPosition, trip.pickupPosition, 0.2),
            etaMinutes: 22,
          ),
        );
        _addNotification(
          'Return trip started',
          '${_demoDriver.name} has left school and is on the way to drop your child.',
        );
        _startSimulation();
        break;
      case TripPhase.returnTripStarted:
        _addNotification(
          'Driver arriving soon',
          'Bus is about ${notifyMinutesBefore} min away for drop-off.',
        );
        state = state.copyWith(
          liveTrip: trip.copyWith(
            phase: TripPhase.driverWaitingForPickup,
            driverPosition: trip.pickupPosition,
            etaMinutes: 0,
          ),
        );
        _addNotification(
          'Driver at drop-off',
          '${_demoDriver.name} is waiting at the stop. Please pick up your child.',
        );
        break;
      case TripPhase.driverWaitingForPickup:
        state = state.copyWith(
          liveTrip: trip.copyWith(phase: TripPhase.childDroppedOff),
        );
        _addNotification(
          'Child dropped off',
          'Your child has been picked up. Have a great day!',
        );
        break;
      case TripPhase.childDroppedOff:
        // End trip; clear live trip
        state = state.copyWith(liveTrip: null);
        break;
    }
  }

  /// Called when parent confirms "child picked up" (press and hold at pickup).
  void parentConfirmedChildPickedUp() {
    final trip = state.liveTrip;
    if (trip == null || trip.phase != TripPhase.driverWaitingAtPickup) return;
    // In real app driver would also confirm; for demo we advance after parent confirm
    advancePhase();
  }

  /// Called when parent confirms "child dropped off" (press and hold at drop-off).
  void parentConfirmedChildDroppedOff() {
    final trip = state.liveTrip;
    if (trip == null || trip.phase != TripPhase.driverWaitingForPickup) return;
    advancePhase();
  }

  void updateDriverPosition(LatLng position, int etaMinutes) {
    final trip = state.liveTrip;
    if (trip == null) return;
    state = state.copyWith(
      liveTrip: trip.copyWith(driverPosition: position, etaMinutes: etaMinutes),
    );
  }

  void endDemoTrip() {
    _simulationTimer?.cancel();
    state = state.copyWith(liveTrip: null);
  }
}

extension on LiveTrip {
  LiveTrip copyWith({
    LatLng? driverPosition,
    int? etaMinutes,
    TripPhase? phase,
  }) {
    return LiveTrip(
      driver: driver,
      driverPosition: driverPosition ?? this.driverPosition,
      etaMinutes: etaMinutes ?? this.etaMinutes,
      phase: phase ?? this.phase,
      pickupPosition: pickupPosition,
      schoolPosition: schoolPosition,
      childName: childName,
    );
  }
}

final demoTripProvider =
    NotifierProvider<DemoTripNotifier, DemoTripState>(DemoTripNotifier.new);
