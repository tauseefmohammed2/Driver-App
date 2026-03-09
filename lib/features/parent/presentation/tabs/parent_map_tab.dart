import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/demo_trip_provider.dart';
import '../../domain/live_trip.dart';
import '../../domain/trip_state.dart';
import '../widgets/driver_detail_sheet.dart';

class ParentMapTab extends ConsumerStatefulWidget {
  const ParentMapTab({super.key});

  @override
  ConsumerState<ParentMapTab> createState() => _ParentMapTabState();
}

class _ParentMapTabState extends ConsumerState<ParentMapTab> {
  GoogleMapController? _mapController;
  static const LatLng _defaultCenter = LatLng(37.78, -122.41);
  static const double _defaultZoom = 13;

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController c) {
    _mapController = c;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(demoTripProvider);
    final trip = state.liveTrip;

    final pickup = trip?.pickupPosition ?? _defaultCenter;
    final school = trip?.schoolPosition ?? _defaultCenter;
    final driverPos = trip?.driverPosition;
    final bounds = _boundsFrom([pickup, school, if (driverPos != null) driverPos]);

    final Set<Marker> markers = {};
    markers.add(
      Marker(
        markerId: const MarkerId('pickup'),
        position: pickup,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Pickup'),
      ),
    );
    markers.add(
      Marker(
        markerId: const MarkerId('school'),
        position: school,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
        infoWindow: const InfoWindow(title: 'School'),
      ),
    );
    if (driverPos != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: driverPos,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(title: trip!.driver.name),
          onTap: () => _openDriverSheet(context, trip),
        ),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: GoogleMap(
            onMapCreated: _onMapCreated,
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
              bottom: 180,
              left: 16,
              right: 16,
            ),
            onTap: (_) {},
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
                          'School Bus Tracker',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (trip != null) ...[
                        const SizedBox(width: 12),
                        _StatusPill(phase: trip.phase),
                      ],
                    ],
                  ),
                  if (trip != null) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => ref.read(demoTripProvider.notifier).advancePhase(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.skip_next_rounded, size: 18, color: theme.colorScheme.primary),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Next step',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => ref.read(demoTripProvider.notifier).endDemoTrip(),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainer.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.stop_rounded,
                                size: 20,
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (trip != null) ...[
          Positioned(
            left: 16,
            right: 16,
            bottom: 140,
            child: _DriverCard(
              trip: trip,
              onTap: () => _openDriverSheet(context, trip),
              onCall: () => _launchCall(trip.driver.phoneNumber),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 270,
            child: _MapCenterButton(
              onPressed: () => _centerMapOnTrip(trip),
            ),
          ),
        ]
        else
          Positioned(
            left: 24,
            right: 24,
            bottom: 120,
            child: _NoActiveTripCard(
              theme: theme,
              onStartDemo: () => ref.read(demoTripProvider.notifier).startDemoTrip(),
            ),
          ),
      ],
    );
  }

  void _centerMapOnTrip(LiveTrip trip) {
    final b = _boundsFrom([
      trip.pickupPosition,
      trip.schoolPosition,
      trip.driverPosition,
    ]);
    if (b != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(b, 80),
      );
    }
  }

  void _openDriverSheet(BuildContext context, LiveTrip trip) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DriverDetailSheet(
        driver: trip.driver,
        onCall: () => _launchCall(trip.driver.phoneNumber),
      ),
    );
  }

  Future<void> _launchCall(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), ''));
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open dialer: $phone')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Call $phone')),
        );
      }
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
    final latDelta = (bounds.northeast.latitude - bounds.southwest.latitude) * padding;
    final lngDelta = (bounds.northeast.longitude - bounds.southwest.longitude) * padding;
    final maxDelta = latDelta > lngDelta ? latDelta : lngDelta;
    if (maxDelta <= 0) return _defaultZoom;
    return (13 - (maxDelta * 80)).clamp(10.0, 16.0);
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.phase});

  final TripPhase phase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = switch (phase) {
      TripPhase.driverEnRouteToPickup => 'On the way',
      TripPhase.driverWaitingAtPickup => 'At pickup',
      TripPhase.enRouteToSchool => 'To school',
      TripPhase.childAtSchool => 'At school',
      TripPhase.returnTripStarted => 'Returning',
      TripPhase.driverWaitingForPickup => 'At drop-off',
      TripPhase.childDroppedOff => 'Complete',
      TripPhase.idle => 'No trip',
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

/// ETA with context: "X min to pickup" / "X min to school" / "X min to home" / "At pickup" / "At drop-off"
class _EtaDisplay extends StatelessWidget {
  const _EtaDisplay({required this.phase, required this.etaMinutes, this.compact = false});

  final TripPhase phase;
  final int etaMinutes;
  final bool compact;

  String get _etaText {
    switch (phase) {
      case TripPhase.driverEnRouteToPickup:
        return etaMinutes > 0 ? '$etaMinutes min to pickup' : 'At pickup';
      case TripPhase.driverWaitingAtPickup:
        return 'At pickup';
      case TripPhase.enRouteToSchool:
        return etaMinutes > 0 ? '$etaMinutes min to school' : 'At school';
      case TripPhase.childAtSchool:
        return 'At school';
      case TripPhase.returnTripStarted:
        return etaMinutes > 0 ? '$etaMinutes min to home' : 'At drop-off';
      case TripPhase.driverWaitingForPickup:
        return 'At drop-off';
      case TripPhase.childDroppedOff:
        return 'Complete';
      default:
        return '—';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.primary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        _etaText,
        style: (compact ? theme.textTheme.labelLarge : theme.textTheme.titleMedium)?.copyWith(
          fontWeight: FontWeight.w700,
          color: colorScheme.primary,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _BusPlateChip extends StatelessWidget {
  const _BusPlateChip({required this.plateNumber});

  final String plateNumber;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.directions_bus_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: theme.colorScheme.outline.withOpacity(0.5),
              width: 1,
            ),
          ),
          child: Text(
            plateNumber,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({
    required this.trip,
    required this.onTap,
    required this.onCall,
  });

  final LiveTrip trip;
  final VoidCallback onTap;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = trip.driver;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer.withOpacity(0.95),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      d.name.isNotEmpty ? d.name[0].toUpperCase() : '?',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(
                            d.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.star_rounded, size: 16, color: theme.colorScheme.primary),
                          Text(
                            d.rating.toStringAsFixed(1),
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _EtaDisplay(
                        phase: trip.phase,
                        etaMinutes: trip.etaMinutes,
                        compact: true,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _BusPlateChip(plateNumber: d.vehicleInfo.plateNumber),
                          const Spacer(),
                          Text(
                            'Tap for details',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: onCall,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.phone_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
        ),
      ),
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
  const _NoActiveTripCard({required this.theme, required this.onStartDemo});

  final ThemeData theme;
  final VoidCallback onStartDemo;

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
                'No active trip',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Start a demo trip to track the bus and driver on the map.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onStartDemo,
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                label: const Text('Start demo'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

