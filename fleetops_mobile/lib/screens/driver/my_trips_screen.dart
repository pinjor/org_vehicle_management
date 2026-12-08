import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/auth_state.dart';
import '../../state/fleet_state.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/driver_cta.dart';
import '../../utils/mobile.dart';
import '../../utils/route_summary.dart';
import '../../widgets/common.dart';
import 'driver_dashboard_screen.dart';
import 'trip_detail_screen.dart';

class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({super.key});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  String _tab = 'pending';
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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

  bool _matchesSearch(TripRecord t) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    final hay =
        '${t.requesterName ?? ''} ${routeLineCompact(t.routePoints) ?? ''} ${t.status} ${t.vehicles?['registration_number'] ?? ''} ${t.vehicles?['name'] ?? ''}'
            .toLowerCase();
    return hay.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<DriverTripsController>();
    final open = trips.active.where(_matchesSearch).toList();
    final pending = open.where((t) => isDriverPendingTrip(t.status)).toList();
    final live = open.where((t) => !isDriverPendingTrip(t.status)).toList();
    final completed = trips.items
        .where((t) => const {'completed', 'cancelled', 'breakdown'}.contains(t.status))
        .where(_matchesSearch)
        .toList();

    final rows = switch (_tab) {
      'live' => live,
      'completed' => completed,
      _ => pending,
    };
    final emptyTitle = switch (_tab) {
      'live' => 'No live trips',
      'completed' => 'No completed trips',
      _ => 'Nothing pending',
    };
    final emptyDesc = switch (_tab) {
      'live' => 'Trips underway show here.',
      'completed' => 'Past trips show here.',
      _ => 'Assigned trips waiting for Accept or Start.',
    };

    final pad = MobileLayout.pagePadding(context);

    return RefreshIndicator(
      onRefresh: _reload,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListStatusTabs(
                    value: _tab,
                    onChanged: (v) => setState(() => _tab = v),
                    pendingCount: pending.length,
                    liveCount: live.length,
                    completedCount: completed.length,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search trips…',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      filled: true,
                      fillColor: FleetTheme.searchFill,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFD8D8D8)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFD8D8D8)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (trips.loading && trips.items.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (trips.items.isEmpty)
            const SliverEmpty(
              title: 'No trips yet',
              desc: 'Pull to refresh when assigned.',
            )
          else if (rows.isEmpty)
            SliverEmpty(title: emptyTitle, desc: emptyDesc)
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad.left, 12, pad.right, pad.bottom),
              sliver: SliverList.separated(
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final t = rows[i];
                  if (_tab == 'completed') {
                    return _HistoryTripCard(trip: t);
                  }
                  final emphasize = (_tab == 'live' || (_tab == 'pending' && live.isEmpty)) && i == 0;
                  return DriverTripCard(
                    trip: t,
                    emphasize: emphasize,
                    busy: trips.advancing,
                    onAdvance: (cta) => _advance(t, cta),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class SliverEmpty extends StatelessWidget {
  const SliverEmpty({super.key, required this.title, required this.desc});
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              desc,
              textAlign: TextAlign.center,
              style: const TextStyle(color: FleetTheme.mutedFg, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTripCard extends StatelessWidget {
  const _HistoryTripCard({required this.trip});
  final TripRecord trip;

  @override
  Widget build(BuildContext context) {
    final t = trip;
    return Material(
      color: FleetTheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: t.id)),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: FleetTheme.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WhenRail(at: t.pickupAt ?? t.createdAt, stretch: true),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 9, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          routeLineCompact(t.routePoints) ?? t.requesterName ?? 'Trip',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        if (t.requesterName != null && t.requesterName!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            t.requesterName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: FleetTheme.mutedFg),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Center(
                    child: StatusChip(prettyStatus(t.status), tone: statusTone(t.status)),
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
