import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../data/driver_route_provider.dart';
import '../../data/driver_trip_provider.dart';
import '../../domain/route_stop.dart';

class DriverMapTab extends ConsumerStatefulWidget {
  const DriverMapTab({super.key});

  @override
  ConsumerState<DriverMapTab> createState() => _DriverMapTabState();
}

class _DriverMapTabState extends ConsumerState<DriverMapTab> {
  GoogleMapController? _mapController;
  static const LatLng _defaultCenter = LatLng(37.78, -122.41);
  static const double _defaultZoom = 13;

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final routeData = ref.watch(driverRouteProvider);
    final tripState = ref.watch(driverTripProvider);

    final stops = tripState.currentRoute.isNotEmpty
        ? tripState.currentRoute
        : routeData.stops;
    final driverPos = tripState.driverPosition;
    final allPoints = [
      ...stops.map((s) => s.position),
      if (driverPos != null) driverPos,
    ];
    final bounds = _boundsFrom(allPoints);

    final Set<Marker> markers = {};
    for (final stop in stops) {
      markers.add(
        Marker(
          markerId: MarkerId(stop.id),
          position: stop.position,
          icon: stop.type == StopType.school
              ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet)
              : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: InfoWindow(title: stop.name, snippet: stop.address),
        ),
      );
    }
    if (driverPos != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: driverPos,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(title: 'Your position'),
        ),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: GoogleMap(
            onMapCreated: (c) => _mapController = c,
            initialCameraPosition: CameraPosition(
              target: _centerOfBounds(bounds) ?? _defaultCenter,
              zoom: bounds != null ? _zoomToFit(bounds) : _defaultZoom,
            ),
            markers: markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 16,
              bottom: 220,
              left: 16,
              right: 16,
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'My Route',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _DriverStatusPill(phase: tripState.phase, leg: tripState.leg),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _DriverSummaryChips(state: tripState),
                ],
              ),
            ),
          ),
        ),
        if (tripState.isActive && tripState.currentStop != null) ...[
          Positioned(
            right: 16,
            bottom: 240 + bottomSafe,
            child: _MapCenterButton(
              onPressed: () => _centerMapOnRoute(tripState),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 100 + bottomSafe,
            child: _DriverBottomCard(
              state: tripState,
              onStartWait: () =>
                  ref.read(driverTripProvider.notifier).startWaitAtCurrentStop(),
              onConfirmHandled: () => ref
                  .read(driverTripProvider.notifier)
                  .confirmCurrentStopHandled(),
              onSkipStop: () =>
                  ref.read(driverTripProvider.notifier).skipCurrentStop(),
              onConfirmArrivedSchool: () => ref
                  .read(driverTripProvider.notifier)
                  .confirmArrivedAtSchool(),
            ),
          ),
        ] else ...[
          Positioned(
            left: 24,
            right: 24,
            bottom: 120,
            child: _NoActiveTripCard(
              theme: theme,
              onStartMorning: () =>
                  ref.read(driverTripProvider.notifier).startMorningLeg(),
              onStartReturn: () =>
                  ref.read(driverTripProvider.notifier).startReturnLeg(),
            ),
          ),
        ],
      ],
    );
  }

  void _centerMapOnRoute(DriverTripState state) {
    final points = [
      ...state.currentRoute.map((s) => s.position),
      if (state.driverPosition != null) state.driverPosition!,
    ];
    final b = _boundsFrom(points);
    if (b != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(b, 80),
      );
    }
  }

  LatLngBounds? _boundsFrom(List<LatLng> points) {
    if (points.isEmpty) return null;
    double sLat = points.first.latitude, nLat = sLat;
    double wLng = points.first.longitude, eLng = wLng;
    for (final p in points) {
      if (p.latitude < sLat) sLat = p.latitude;
      if (p.latitude > nLat) nLat = p.latitude;
      if (p.longitude < wLng) wLng = p.longitude;
      if (p.longitude > eLng) eLng = p.longitude;
    }
    return LatLngBounds(
      southwest: LatLng(sLat, wLng),
      northeast: LatLng(nLat, eLng),
    );
  }

  LatLng? _centerOfBounds(LatLngBounds? bounds) {
    if (bounds == null) return null;
    return LatLng(
      (bounds.southwest.latitude + bounds.northeast.latitude) / 2,
      (bounds.southwest.longitude + bounds.northeast.longitude) / 2,
    );
  }

  double _zoomToFit(LatLngBounds bounds) {
    const padding = 1.5;
    final latDelta =
        (bounds.northeast.latitude - bounds.southwest.latitude) * padding;
    final lngDelta =
        (bounds.northeast.longitude - bounds.southwest.longitude) * padding;
    final maxDelta = latDelta > lngDelta ? latDelta : lngDelta;
    if (maxDelta <= 0) return _defaultZoom;
    return (13 - (maxDelta * 80)).clamp(10.0, 16.0);
  }
}

class _DriverStatusPill extends StatelessWidget {
  const _DriverStatusPill({required this.phase, required this.leg});

  final DriverTripPhase phase;
  final DriverLeg leg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = leg == DriverLeg.morningToSchool ? 'Morning' : 'Return';
    final label = switch (phase) {
      DriverTripPhase.idle => '$base trip not started',
      DriverTripPhase.enRouteToFirstStop =>
        '$base trip • driving to first stop',
      DriverTripPhase.enRouteBetweenStops =>
        '$base trip • driving between stops',
      DriverTripPhase.waitingAtStop => 'Waiting at stop (5 min)',
      DriverTripPhase.enRouteToSchool => 'Driving to school',
      DriverTripPhase.atSchool => 'At school',
      DriverTripPhase.enRouteFromSchool => 'Leaving school',
      DriverTripPhase.waitingAtDropoff => 'Waiting at drop-off (5 min)',
      DriverTripPhase.completed => '$base trip completed',
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer.withOpacity(0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.outline.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _DriverSummaryChips extends StatelessWidget {
  const _DriverSummaryChips({required this.state});

  final DriverTripState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final total = state.totalRouteMinutes;
    final remaining = state.remainingRouteMinutes;
    final stopsRemaining = state.isActive
        ? (state.currentRoute.length - state.currentStopIndex)
        : state.currentRoute.length;

    final trafficLabel = _trafficLabel();

    return Row(
      children: [
        _Chip(
          icon: Icons.route_rounded,
          label: '$stopsRemaining stops',
        ),
        const SizedBox(width: 8),
        _Chip(
          icon: Icons.schedule_rounded,
          label: remaining > 0 ? '$remaining min left' : '$total min route',
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.secondary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.traffic_rounded,
                  size: 16, color: colorScheme.secondary),
              const SizedBox(width: 4),
              Text(
                trafficLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.secondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _trafficLabel() {
    final hour = DateTime.now().hour;
    if (hour >= 7 && hour <= 9) return 'Typical: heavy traffic';
    if (hour >= 15 && hour <= 17) return 'Typical: moderate traffic';
    return 'Typical: light traffic';
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapCenterButton extends StatelessWidget {
  const _MapCenterButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainer,
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          child: Icon(
            Icons.my_location_rounded,
            size: 24,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _NoActiveTripCard extends StatelessWidget {
  const _NoActiveTripCard({
    required this.theme,
    required this.onStartMorning,
    required this.onStartReturn,
  });

  final ThemeData theme;
  final VoidCallback onStartMorning;
  final VoidCallback onStartReturn;

  @override
  Widget build(BuildContext context) {
    final colorScheme = theme.colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer.withOpacity(0.95),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.directions_bus_rounded,
                  size: 40,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Start your shift',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose which trip to start. You’ll see all stops and timings just like in modern ride apps.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onStartMorning,
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                label: const Text('Start morning trip'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onStartReturn,
                icon: const Icon(Icons.replay_rounded, size: 20),
                label: const Text('Start return from school'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DriverBottomCard extends StatelessWidget {
  const _DriverBottomCard({
    required this.state,
    required this.onStartWait,
    required this.onConfirmHandled,
    required this.onSkipStop,
    required this.onConfirmArrivedSchool,
  });

  final DriverTripState state;
  final VoidCallback onStartWait;
  final VoidCallback onConfirmHandled;
  final VoidCallback onSkipStop;
  final VoidCallback onConfirmArrivedSchool;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final stop = state.currentStop;

    if (stop == null) return const SizedBox.shrink();

    final isSchool = stop.type == StopType.school;
    final isWaiting = state.phase == DriverTripPhase.waitingAtStop ||
        state.phase == DriverTripPhase.waitingAtDropoff;

    final seconds = state.waitSecondsRemaining ?? 0;
    final minutesPart = seconds ~/ 60;
    final secondsPart = seconds % 60;
    final countdown =
        '${minutesPart.toString().padLeft(2, '0')}:${secondsPart.toString().padLeft(2, '0')}';

    final title = isSchool
        ? (state.leg == DriverLeg.morningToSchool
            ? 'Arrive at school'
            : 'Drop students at school')
        : stop.name;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer.withOpacity(0.96),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 24,
                offset: const Offset(0, -10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      isSchool
                          ? Icons.school_rounded
                          : Icons.location_on_rounded,
                      size: 24,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        if (!isSchool)
                          Text(
                            stop.address,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    '${state.currentStopIndex + 1}/${state.currentRoute.length}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (isWaiting && seconds > 0) ...[
                Row(
                  children: [
                    Icon(Icons.timer_rounded,
                        size: 18, color: colorScheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Waiting • $countdown remaining',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ] else if (!isSchool) ...[
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 18, color: colorScheme.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'When you reach this stop, start a 5-minute timer and wait for students.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (isSchool && state.phase == DriverTripPhase.atSchool) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onConfirmArrivedSchool,
                    child: const Text('Hold to confirm school arrival'),
                  ),
                ),
              ] else if (!isWaiting) ...[
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: onStartWait,
                        child: const Text('Start 5 min wait'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: onSkipStop,
                      icon: Icon(Icons.skip_next_rounded,
                          color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: onConfirmHandled,
                        child: Text(
                          state.leg == DriverLeg.morningToSchool
                              ? 'Hold to confirm boarded'
                              : 'Hold to confirm dropped',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: onSkipStop,
                      icon: Icon(Icons.skip_next_rounded,
                          color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
