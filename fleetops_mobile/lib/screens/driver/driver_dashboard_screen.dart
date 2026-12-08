import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/auth_state.dart';
import '../../state/fleet_state.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/driver_cta.dart';
import '../../utils/phone.dart';
import '../../utils/route_summary.dart';
import '../../widgets/common.dart';
import 'trip_detail_screen.dart';

String driverTripLabel(String status, {bool emphasize = false}) {
  if (emphasize) return 'Next trip';
  switch (status) {
    case 'driver_assigned':
    case 'driver_confirmed':
      return 'New trip';
    case 'heading_to_pickup':
    case 'arrived_pickup':
      return 'To pickup';
    case 'passenger_picked_up':
    case 'in_transit':
    case 'stop_reached':
      return 'On the way';
    case 'destination_reached':
    case 'passenger_dropped':
      return 'At drop-off';
    case 'return_pending':
    case 'return_in_transit':
      return 'Return trip';
    case 'completed':
      return 'Finished';
    case 'cancelled':
    case 'breakdown':
      return 'Ended';
    default:
      return 'Your trip';
  }
}

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    final id = context.read<AuthState>().user?.driverId;
    if (id == null) return;
    await context.read<DriverTripsController>().load(id);
  }

  Future<void> _advance(TripRecord trip, DriverCta cta) async {
    final driverId = context.read<AuthState>().user?.driverId;
    final ctrl = context.read<DriverTripsController>();
    try {
      await ctrl.advance(trip.id, cta.action);
      if (driverId != null) await ctrl.load(driverId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(cta.label)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final trips = context.watch<DriverTripsController>();
    final open = trips.active;
    final pending = open.where((t) => isDriverPendingTrip(t.status)).toList();
    final live = open.where((t) => !isDriverPendingTrip(t.status)).toList();

    if (auth.user?.driverId == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Driver profile not linked. Contact admin.',
            textAlign: TextAlign.center,
            style: TextStyle(color: FleetTheme.mutedFg),
          ),
        ),
      );
    }

    final viewBottom = MediaQuery.viewPaddingOf(context).bottom;
    final empty = live.isEmpty && pending.isEmpty;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + viewBottom),
          children: [
            if (trips.loading && empty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (empty) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: FleetTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: FleetTheme.border),
                ),
                child: const Text(
                  'No active trips. Pull to refresh when a trip is assigned.',
                  style: TextStyle(color: FleetTheme.mutedFg, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 16),
              const RideMapIllustration(height: 140),
            ] else ...[
              if (live.isNotEmpty) ...[
                Text(
                  'LIVE · ${live.length}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: FleetTheme.mutedFg,
                  ),
                ),
                const SizedBox(height: 8),
                ...live.asMap().entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DriverTripCard(
                      trip: e.value,
                      emphasize: e.key == 0,
                      busy: trips.advancing,
                      onAdvance: (cta) => _advance(e.value, cta),
                    ),
                  ),
                ),
              ],
              if (pending.isNotEmpty) ...[
                if (live.isNotEmpty) const SizedBox(height: 8),
                Text(
                  'PENDING · ${pending.length}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: FleetTheme.mutedFg,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Accept or start when ready',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: FleetTheme.mutedFg),
                ),
                const SizedBox(height: 8),
                ...pending.asMap().entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DriverTripCard(
                      trip: e.value,
                      emphasize: live.isEmpty && e.key == 0,
                      busy: trips.advancing,
                      onAdvance: (cta) => _advance(e.value, cta),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class DriverTripCard extends StatelessWidget {
  const DriverTripCard({
    super.key,
    required this.trip,
    required this.onAdvance,
    this.emphasize = false,
    this.busy = false,
  });

  final TripRecord trip;
  final bool emphasize;
  final bool busy;
  final void Function(DriverCta cta) onAdvance;

  @override
  Widget build(BuildContext context) {
    final cta = simplifiedDriverCta(trip.status);
    final route = routeLineCompact(trip.routePoints) ?? '—';
    final paxName = trip.requesterName?.trim().isNotEmpty == true ? trip.requesterName! : 'Passenger';
    final phone = trip.requesterPhone?.trim();
    final pax = trip.passengerCount;

    Widget? footer;
    if (cta != null) {
      footer = DriverCtaButton(
        label: cta.label,
        kind: cta.kind.name,
        busy: busy,
        onPressed: () => onAdvance(cta),
      );
    }

    return OpsCard(
      emphasize: emphasize,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: trip.id)),
      ),
      footer: footer,
      leading: WhenRail(at: trip.pickupAt ?? trip.createdAt, stretch: true),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driverTripLabel(trip.status, emphasize: emphasize),
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: FleetTheme.mutedFg),
                ),
                const SizedBox(height: 2),
                const Text('Passenger', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: FleetTheme.mutedFg)),
                Text(paxName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                if (phone != null && phone.isNotEmpty)
                  Text(
                    formatBdPhone(phone),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: FleetTheme.mutedFg),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              route,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, height: 1.3),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusChip(prettyStatus(trip.status), tone: statusTone(trip.status)),
              if (pax != null) ...[
                const SizedBox(height: 4),
                Text(
                  '$pax pax',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: FleetTheme.mutedFg),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
