/// Represents the current phase of the child's bus trip (morning or afternoon).
enum TripPhase {
  /// No active trip.
  idle,

  /// Driver is on the way to pickup (morning).
  driverEnRouteToPickup,

  /// Driver has arrived at pickup and is waiting for the child.
  driverWaitingAtPickup,

  /// Child has been picked up; bus is en route to school.
  enRouteToSchool,

  /// Bus has arrived at school.
  childAtSchool,

  /// Driver has left school; returning to drop the child (afternoon).
  returnTripStarted,

  /// Driver has arrived at drop-off; waiting for parent to pick up child.
  driverWaitingForPickup,

  /// Child has been handed off to parent (trip complete).
  childDroppedOff,
}

extension TripPhaseX on TripPhase {
  bool get isMorning => switch (this) {
        TripPhase.driverEnRouteToPickup ||
        TripPhase.driverWaitingAtPickup ||
        TripPhase.enRouteToSchool ||
        TripPhase.childAtSchool =>
          true,
        _ => false,
      };

  bool get isAfternoon => switch (this) {
        TripPhase.returnTripStarted ||
        TripPhase.driverWaitingForPickup ||
        TripPhase.childDroppedOff =>
          true,
        _ => false,
      };

  bool get canParentConfirmPickup => this == TripPhase.driverWaitingAtPickup;
  bool get canParentConfirmDropOff => this == TripPhase.driverWaitingForPickup;
  bool get isWaitingForConfirmation =>
      this == TripPhase.driverWaitingAtPickup ||
      this == TripPhase.driverWaitingForPickup;
}
