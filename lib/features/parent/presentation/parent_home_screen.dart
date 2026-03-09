import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo_trip_provider.dart';
import '../domain/trip_state.dart';
import 'tabs/parent_alerts_tab.dart';
import 'tabs/parent_map_tab.dart';
import 'tabs/parent_ride_history_tab.dart';
import 'widgets/hold_to_confirm_button.dart';
import 'widgets/top_confirmation_banner.dart';

class ParentHomeScreen extends ConsumerStatefulWidget {
  const ParentHomeScreen({super.key});

  static const routeName = 'parentHome';

  @override
  ConsumerState<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends ConsumerState<ParentHomeScreen> {
  int _currentIndex = 0;

  static const _tabs = [
    _TabInfo(label: 'Map', icon: Icons.map_outlined, iconActive: Icons.map_rounded),
    _TabInfo(label: 'Trips', icon: Icons.schedule_outlined, iconActive: Icons.schedule_rounded),
    _TabInfo(label: 'Alerts', icon: Icons.notifications_outlined, iconActive: Icons.notifications_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(demoTripProvider);
    final trip = state.liveTrip;
    final phase = trip?.phase ?? TripPhase.idle;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          ParentMapTab(),
          ParentRideHistoryTab(),
          ParentAlertsTab(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(theme),
      bottomSheet: phase.isWaitingForConfirmation ? _buildConfirmSheet(phase) : null,
    );
  }

  Widget _buildBottomNav(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer.withOpacity(0.95),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_tabs.length, (i) {
                final t = _tabs[i];
                final isSelected = _currentIndex == i;
                return Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => setState(() => _currentIndex = i),
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? t.iconActive : t.icon,
                              size: 24,
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant.withOpacity(0.7),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t.label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildConfirmSheet(TripPhase phase) {
    final notifier = ref.read(demoTripProvider.notifier);
    if (phase.canParentConfirmPickup) {
      return Material(
        type: MaterialType.transparency,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              child: HoldToConfirmButton(
                label: 'Hold to confirm child picked up',
                warningMessage: 'Only mark if 100% sure your child has boarded the bus.',
                onConfirmed: () {
                  notifier.parentConfirmedChildPickedUp();
                  if (mounted) {
                    showTopConfirmationBanner(
                      context,
                      message: 'Child pickup confirmed',
                    );
                  }
                },
              ),
            ),
          ),
        ),
      );
    }
    if (phase.canParentConfirmDropOff) {
      return Material(
        type: MaterialType.transparency,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              child: HoldToConfirmButton(
                label: 'Hold to confirm child picked up by you',
                warningMessage: 'Only mark if 100% sure you have collected your child.',
                onConfirmed: () {
                  notifier.parentConfirmedChildDroppedOff();
                  if (mounted) {
                    showTopConfirmationBanner(
                      context,
                      message: 'Child drop-off confirmed',
                    );
                  }
                },
              ),
            ),
          ),
        ),
      );
    }
    return null;
  }

}

class _TabInfo {
  const _TabInfo({
    required this.label,
    required this.icon,
    required this.iconActive,
  });
  final String label;
  final IconData icon;
  final IconData iconActive;
}
