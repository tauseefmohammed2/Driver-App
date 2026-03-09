import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../domain/route_stop.dart';
import '../domain/route_student.dart';
import 'driver_route_provider.dart';

/// Which leg of the day the driver is on.
enum DriverLeg { morningToSchool, returnFromSchool }

/// Fine-grained driver trip phase.
enum DriverTripPhase {
  idle,
  enRouteToFirstStop,
  enRouteBetweenStops,
  waitingAtStop,
  enRouteToSchool,
  atSchool,
  enRouteFromSchool,
  waitingAtDropoff,
  completed,
}

class DriverTripState {
  const DriverTripState({
    required this.morningRoute,
    required this.returnRoute,
    required this.leg,
    required this.phase,
    required this.currentStopIndex,
    required this.waitSecondsRemaining,
    required this.isActive,
    required this.driverPosition,
    required this.totalRouteMinutes,
    required this.remainingRouteMinutes,
  });

  /// Ordered stops for the morning leg: child stops → school.
  final List<RouteStop> morningRoute;

  /// Ordered stops for the return leg: school → child stops.
  final List<RouteStop> returnRoute;

  final DriverLeg leg;
  final DriverTripPhase phase;

  /// Index into the current leg's route; -1 means not started yet.
  final int currentStopIndex;

  /// Remaining wait time (seconds) at the current stop, if waiting.
  final int? waitSecondsRemaining;

  /// Whether a trip is currently in progress (any leg).
  final bool isActive;

  /// Approximate driver position used for map centering when GPS is not wired.
  final LatLng? driverPosition;

  /// Estimated total minutes for the full leg (all stops).
  final int totalRouteMinutes;

  /// Estimated remaining minutes for this leg from the current stop onwards.
  final int remainingRouteMinutes;

  List<RouteStop> get currentRoute =>
      leg == DriverLeg.morningToSchool ? morningRoute : returnRoute;

  RouteStop? get currentStop =>
      (currentStopIndex >= 0 && currentStopIndex < currentRoute.length)
          ? currentRoute[currentStopIndex]
          : null;

  DriverTripState copyWith({
    List<RouteStop>? morningRoute,
    List<RouteStop>? returnRoute,
    DriverLeg? leg,
    DriverTripPhase? phase,
    int? currentStopIndex,
    int? waitSecondsRemaining,
    bool? isActive,
    LatLng? driverPosition,
    int? totalRouteMinutes,
    int? remainingRouteMinutes,
  }) {
    return DriverTripState(
      morningRoute: morningRoute ?? this.morningRoute,
      returnRoute: returnRoute ?? this.returnRoute,
      leg: leg ?? this.leg,
      phase: phase ?? this.phase,
      currentStopIndex: currentStopIndex ?? this.currentStopIndex,
      waitSecondsRemaining: waitSecondsRemaining ?? this.waitSecondsRemaining,
      isActive: isActive ?? this.isActive,
      driverPosition: driverPosition ?? this.driverPosition,
      totalRouteMinutes: totalRouteMinutes ?? this.totalRouteMinutes,
      remainingRouteMinutes:
          remainingRouteMinutes ?? this.remainingRouteMinutes,
    );
  }
}

class DriverTripNotifier extends Notifier<DriverTripState> {
  static const int perLegDriveMinutesPerSegment = 4;
  static const int perStopWaitMinutes = 5;
  Timer? _waitTimer;

  @override
  DriverTripState build() {
    ref.onDispose(_dispose);
    final routeData = ref.read(driverRouteProvider);

    // Morning: all non-school stops followed by the school.
    final stops = routeData.stops;
    final pickupStops =
        stops.where((s) => s.type == StopType.pickup).toList()..sort(
            (a, b) => a.order.compareTo(b.order),
          );
    final schoolStops =
        stops.where((s) => s.type == StopType.school).toList()..sort(
            (a, b) => a.order.compareTo(b.order),
          );

    final morningRoute = [
      ...pickupStops,
      if (schoolStops.isNotEmpty) schoolStops.first,
    ];

    // Return: start at school (if present), then drop-off stops in reverse.
    final returnRoute = [
      if (schoolStops.isNotEmpty) schoolStops.first,
      ...pickupStops.reversed,
    ];

    final totalMinutes =
        _estimateLegMinutes(morningRoute.length); // initial leg default

    return DriverTripState(
      morningRoute: morningRoute,
      returnRoute: returnRoute,
      leg: DriverLeg.morningToSchool,
      phase: DriverTripPhase.idle,
      currentStopIndex: -1,
      waitSecondsRemaining: null,
      isActive: false,
      driverPosition: null,
      totalRouteMinutes: totalMinutes,
      remainingRouteMinutes: totalMinutes,
    );
  }

  void _dispose() {
    _waitTimer?.cancel();
  }

  int _estimateLegMinutes(int stopCount) {
    if (stopCount <= 0) return 0;
    final segments = stopCount - 1;
    final driveMinutes = segments * perLegDriveMinutesPerSegment;
    final waitMinutes = stopCount * perStopWaitMinutes;
    return driveMinutes + waitMinutes;
  }

  int _computeRemainingMinutes() {
    final stopsRemaining = state.currentRoute.length - state.currentStopIndex;
    if (stopsRemaining <= 0) return 0;
    final segmentsRemaining = stopsRemaining - 1;

    final driveMinutes = segmentsRemaining * perLegDriveMinutesPerSegment;
    final waitMinutes = stopsRemaining * perStopWaitMinutes;
    return driveMinutes + waitMinutes;
  }

  /// Start the morning leg toward all child stops then school.
  void startMorningLeg() {
    _waitTimer?.cancel();
    final totalMinutes = _estimateLegMinutes(state.morningRoute.length);
    state = state.copyWith(
      leg: DriverLeg.morningToSchool,
      phase: DriverTripPhase.enRouteToFirstStop,
      currentStopIndex: 0,
      waitSecondsRemaining: null,
      isActive: true,
      driverPosition: state.morningRoute.isNotEmpty
          ? state.morningRoute.first.position
          : null,
      totalRouteMinutes: totalMinutes,
      remainingRouteMinutes: totalMinutes,
    );
  }

  /// Start the return leg from school back to child stops.
  void startReturnLeg() {
    _waitTimer?.cancel();
    final totalMinutes = _estimateLegMinutes(state.returnRoute.length);
    state = state.copyWith(
      leg: DriverLeg.returnFromSchool,
      phase: DriverTripPhase.enRouteFromSchool,
      currentStopIndex: 0,
      waitSecondsRemaining: null,
      isActive: true,
      driverPosition: state.returnRoute.isNotEmpty
          ? state.returnRoute.first.position
          : null,
      totalRouteMinutes: totalMinutes,
      remainingRouteMinutes: totalMinutes,
    );
  }

  /// Driver has reached the current stop and is ready to start the 5-minute wait.
  void startWaitAtCurrentStop() {
    final stop = state.currentStop;
    if (!state.isActive || stop == null) return;

    _waitTimer?.cancel();
    const totalSeconds = perStopWaitMinutes * 60;
    state = state.copyWith(
      phase: state.leg == DriverLeg.morningToSchool
          ? DriverTripPhase.waitingAtStop
          : DriverTripPhase.waitingAtDropoff,
      waitSecondsRemaining: totalSeconds,
      driverPosition: stop.position,
      remainingRouteMinutes: _computeRemainingMinutes(),
    );

    _waitTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = state.waitSecondsRemaining ?? 0;
      if (remaining <= 1) {
        timer.cancel();
        state = state.copyWith(waitSecondsRemaining: 0);
      } else {
        state = state.copyWith(waitSecondsRemaining: remaining - 1);
      }
    });
  }

  /// Called when the driver confirms that the child(ren) at the current stop
  /// have boarded the bus (morning) or have been dropped off (return).
  void confirmCurrentStopHandled() {
    final stop = state.currentStop;
    if (!state.isActive || stop == null) return;

    _waitTimer?.cancel();

    // Update in-memory student statuses for this stop (for the list tab).
    final routeData = ref.read(driverRouteProvider);
    final updatedStudents = routeData.students.map((s) {
      if (s.stopId != stop.id) return s;
      final status = state.leg == DriverLeg.morningToSchool
          ? BoardingStatus.onboard
          : BoardingStatus.dropped;
      return RouteStudent(
        id: s.id,
        name: s.name,
        stopId: s.stopId,
        stopName: s.stopName,
        boardingStatus: status,
      );
    }).toList();
    // We don't persist back into driverRouteProvider because it's a simple
    // mock provider; the student list tab computes status from parent trip
    // phase. For a real backend this is where we'd emit an event.

    // Move to the next stop or special phases.
    final isLastStop = state.currentStopIndex == state.currentRoute.length - 1;
    if (isLastStop) {
      if (state.leg == DriverLeg.morningToSchool) {
        // We've reached the school; driver can now confirm arrival.
        state = state.copyWith(
          phase: DriverTripPhase.atSchool,
          waitSecondsRemaining: null,
          driverPosition: stop.position,
          remainingRouteMinutes: 0,
        );
      } else {
        // Final drop-off done; trip completed.
        state = state.copyWith(
          phase: DriverTripPhase.completed,
          waitSecondsRemaining: null,
          driverPosition: stop.position,
          remainingRouteMinutes: 0,
          isActive: false,
        );
      }
    } else {
      final nextIndex = state.currentStopIndex + 1;
      final nextStop = state.currentRoute[nextIndex];
      final nextPhase = state.leg == DriverLeg.morningToSchool
          ? (nextStop.type == StopType.school
              ? DriverTripPhase.enRouteToSchool
              : DriverTripPhase.enRouteBetweenStops)
          : DriverTripPhase.enRouteBetweenStops;
      state = state.copyWith(
        currentStopIndex: nextIndex,
        phase: nextPhase,
        waitSecondsRemaining: null,
        driverPosition: nextStop.position,
        remainingRouteMinutes: _computeRemainingMinutes(),
      );
    }
  }

  /// Call when driver confirms they have arrived at school (end of morning leg).
  void confirmArrivedAtSchool() {
    if (state.leg != DriverLeg.morningToSchool ||
        state.phase != DriverTripPhase.atSchool) {
      return;
    }
    state = state.copyWith(
      phase: DriverTripPhase.completed,
      isActive: false,
      waitSecondsRemaining: null,
      remainingRouteMinutes: 0,
    );
  }

  /// Allow driver to skip a stop (e.g. no student at location).
  void skipCurrentStop() {
    final stop = state.currentStop;
    if (!state.isActive || stop == null) return;
    _waitTimer?.cancel();

    final isLastStop = state.currentStopIndex == state.currentRoute.length - 1;
    if (isLastStop) {
      state = state.copyWith(
        phase: DriverTripPhase.completed,
        isActive: false,
        waitSecondsRemaining: null,
        remainingRouteMinutes: 0,
      );
      return;
    }

    final nextIndex = state.currentStopIndex + 1;
    final nextStop = state.currentRoute[nextIndex];
    state = state.copyWith(
      currentStopIndex: nextIndex,
      phase: DriverTripPhase.enRouteBetweenStops,
      waitSecondsRemaining: null,
      driverPosition: nextStop.position,
      remainingRouteMinutes: _computeRemainingMinutes(),
    );
  }

  /// End the entire trip early.
  void endTrip() {
    _waitTimer?.cancel();
    state = state.copyWith(
      phase: DriverTripPhase.completed,
      isActive: false,
      waitSecondsRemaining: null,
      remainingRouteMinutes: 0,
    );
  }
}

final driverTripProvider =
    NotifierProvider<DriverTripNotifier, DriverTripState>(
        DriverTripNotifier.new);

