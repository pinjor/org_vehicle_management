import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/auth_state.dart';
import '../../state/fleet_state.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/mobile.dart';
import '../../utils/phone.dart';
import '../../utils/route_summary.dart';
import '../../widgets/common.dart';
import 'book_ride_screen.dart';
import 'ride_detail_screen.dart';

const _pendingStatuses = {'submitted', 'under_review', 'approved'};
const _liveStatuses = {'assigned', 'in_progress'};
const _doneStatuses = {'completed', 'cancelled', 'rejected'};

class MyRidesScreen extends StatefulWidget {
  const MyRidesScreen({super.key});

  @override
  State<MyRidesScreen> createState() => _MyRidesScreenState();
}

class _MyRidesScreenState extends State<MyRidesScreen> {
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
    final id = context.read<AuthState>().user?.id;
    if (id == null) return;
    await context.read<RequestsController>().load(id);
  }

  Future<void> _book() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BookRideScreen()),
    );
    _reload();
  }

  bool _matchesSearch(RequestRow r) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    final hay =
        '${r.reference} ${r.purpose ?? ''} ${r.drivers?['full_name'] ?? ''}'.toLowerCase();
    return hay.contains(q);
  }

  List<RequestRow> _bucket(List<RequestRow> all, Set<String> statuses) {
    final rows = all.where((r) => statuses.contains(r.status) && _matchesSearch(r)).toList();
    rows.sort((a, b) => b.pickupAt.compareTo(a.pickupAt));
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final reqs = context.watch<RequestsController>();
    final all = reqs.items;
    final pending = _bucket(all, _pendingStatuses);
    final live = _bucket(all, _liveStatuses);
    final completed = _bucket(all, _doneStatuses);
    final rows = switch (_tab) {
      'live' => live,
      'completed' => completed,
      _ => pending,
    };
    final emptyTitle = switch (_tab) {
      'live' => 'No live rides',
      'completed' => 'No completed rides',
      _ => 'Nothing pending',
    };
    final emptyDesc = switch (_tab) {
      'live' => 'Assigned and active trips show here.',
      'completed' => 'Finished and cancelled rides show here.',
      _ => 'New requests show here until assigned.',
    };

    if (reqs.loading && all.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final pad = MobileLayout.pagePadding(context, bottomExtra: 28);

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
                      hintText: 'Search rides…',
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
          if (all.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('No trips yet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 6),
                    const Text(
                      'Book a vehicle when you need to travel.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: FleetTheme.mutedFg),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton(onPressed: _book, child: const Text('Book ride')),
                  ],
                ),
              ),
            )
          else if (rows.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(emptyTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(
                      emptyDesc,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: FleetTheme.mutedFg),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad.left, 12, pad.right, pad.bottom),
              sliver: SliverList.separated(
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final r = rows[i];
                  return _TripCard(
                    request: r,
                    compact: _tab == 'completed',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => RideDetailScreen(requestId: r.id)),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.request, this.onTap, this.compact = false});

  final RequestRow request;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final title = r.purpose?.trim().isNotEmpty == true ? r.purpose! : 'Your trip';
    final driverName = (r.drivers?['full_name'] as String?)?.trim();
    final driverPhone = (r.drivers?['phone'] as String?)?.trim();
    final plate = (r.vehicles?['registration_number'] as String?) ?? (r.vehicles?['name'] as String?);
    final route = routeLineCompact(r.routePoints);
    final meta = [
      '${r.passengerCount} ${r.passengerCount == 1 ? 'passenger' : 'passengers'}',
      if (plate != null && plate.isNotEmpty) plate,
    ].join(' · ');

    return OpsCard(
      onTap: onTap,
      leading: WhenRail(at: r.pickupAt, stretch: true),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: FleetTheme.mutedFg),
                ),
                if (!compact && driverName != null && driverName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  const Text(
                    'Driver',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: FleetTheme.mutedFg),
                  ),
                  Text(
                    driverName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  if (driverPhone != null && driverPhone.isNotEmpty)
                    Text(
                      formatBdPhone(driverPhone),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: FleetTheme.mutedFg),
                    ),
                ] else if (compact && driverName != null && driverName.isNotEmpty)
                  Text(
                    driverName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              route?.isNotEmpty == true ? route! : '—',
              textAlign: TextAlign.center,
              maxLines: compact ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, height: 1.3),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusChip(prettyStatus(r.status), tone: statusTone(r.status)),
              const SizedBox(height: 4),
              Text(
                meta,
                maxLines: 2,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: FleetTheme.mutedFg),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
