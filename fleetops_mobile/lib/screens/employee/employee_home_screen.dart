import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/auth_state.dart';
import '../../state/fleet_state.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/mobile.dart';
import '../../utils/osm.dart';
import '../../utils/phone.dart';
import '../../utils/route_summary.dart';
import '../../widgets/common.dart';
import 'book_ride_screen.dart';
import 'ride_detail_screen.dart';

class EmployeeHomeScreen extends StatefulWidget {
  const EmployeeHomeScreen({super.key});

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  List<Map<String, dynamic>> _saved = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _reload();
      if (!mounted) return;
      try {
        final locs = await context.read<FleetRepository>().locations();
        if (mounted) setState(() => _saved = locs.take(5).toList());
      } catch (_) {}
    });
  }

  Future<void> _reload() async {
    final id = context.read<AuthState>().user?.id;
    if (id == null) return;
    await context.read<RequestsController>().load(id);
  }

  RequestRow? _banner(List<RequestRow> rows) {
    final live = [...rows].where((r) => r.status == 'in_progress').toList()
      ..sort((a, b) => b.pickupAt.compareTo(a.pickupAt));
    if (live.isNotEmpty) return live.first;
    final waiting = [...rows].where((r) => const {'submitted', 'approved', 'assigned'}.contains(r.status)).toList()
      ..sort((a, b) => a.pickupAt.compareTo(b.pickupAt));
    return waiting.isEmpty ? null : waiting.first;
  }

  Future<void> _book({String? dropName, String? dropAddress, double? lat, double? lng}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookRideScreen(
          initialDropName: dropName,
          initialDropAddress: dropAddress,
          initialDropLat: lat,
          initialDropLng: lng,
        ),
      ),
    );
    _reload();
  }

  IconData _placeIcon(String name, String? type) {
    final hay = '${name.toLowerCase()} ${(type ?? '').toLowerCase()}';
    if (hay.contains('airport')) return Icons.flight;
    if (hay.contains('office') || hay.contains('hq')) return Icons.work_outline;
    return Icons.apartment;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final reqs = context.watch<RequestsController>();
    final first = auth.user?.fullName.split(' ').first;
    final banner = _banner(reqs.items);
    final isLive = banner != null && banner.status == 'in_progress';
    final driverPhone = (banner?.drivers?['phone'] as String?)?.trim();
    final plate = banner?.vehicles?['registration_number'] as String?;

    final viewBottom = MediaQuery.viewPaddingOf(context).bottom;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + viewBottom),
          children: [
          if (banner != null) ...[
              Material(
                color: isLive ? FleetTheme.elevated : const Color(0xFFF8F1E0),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => RideDetailScreen(requestId: banner.id)),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isLive
                            ? FleetTheme.primary.withValues(alpha: 0.28)
                            : FleetTheme.warning.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          WhenRail(at: banner.pickupAt, stretch: true),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isLive ? 'ACTIVE' : 'PENDING',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.8,
                                                color: isLive ? FleetTheme.primary : FleetTheme.warningFg,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            RouteLineText(
                                              routeLineCompact(banner.routePoints) ?? banner.purpose ?? 'Your trip',
                                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      StatusChip(prettyStatus(banner.status), tone: statusTone(banner.status)),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (isLive && banner.drivers?['full_name'] != null) ...[
                                    Text(
                                      banner.drivers!['full_name'] as String,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                    ),
                                    if (driverPhone != null && driverPhone.isNotEmpty)
                                      Text(
                                        formatBdPhone(driverPhone),
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FleetTheme.primary),
                                      ),
                                    if (plate != null) ...[
                                      const SizedBox(height: 4),
                                      Text(plate, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: FleetTheme.mutedFg)),
                                    ],
                                  ] else
                                    Text(
                                      '${banner.passengerCount} ${banner.passengerCount == 1 ? 'passenger' : 'passengers'}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FleetTheme.mutedFg),
                                    ),
                                  const SizedBox(height: 8),
                                  Text(
                                    isLive ? 'Track' : 'View',
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: FleetTheme.primary, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Container(
              decoration: BoxDecoration(
                color: FleetTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: FleetTheme.border),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RideMapIllustration(height: MobileLayout.heroHeight(context)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Where to?',
                                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.4),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    first != null ? 'Hi $first' : 'Book a ride',
                                    style: const TextStyle(
                                      color: FleetTheme.mutedFg,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Material(
                          color: FleetTheme.searchFill,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            onTap: () => _book(),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFD8D8D8)),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.search, size: 20, color: FleetTheme.faint),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Where to?',
                                      style: TextStyle(color: FleetTheme.faint, fontWeight: FontWeight.w600, fontSize: 15),
                                    ),
                                  ),
                                  _ScheduleChip(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton(
                            onPressed: () => _book(),
                            style: FilledButton.styleFrom(
                              backgroundColor: FleetTheme.foreground,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Book ride'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Saved places',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, letterSpacing: -0.15),
            ),
            const SizedBox(height: 10),
            if (_saved.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: FleetTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: FleetTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('No saved places yet', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const Text(
                      'Favorite offices and airports show up here for faster booking.',
                      style: TextStyle(color: FleetTheme.mutedFg, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(onPressed: () => _book(), child: const Text('Start a request')),
                  ],
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: FleetTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: FleetTheme.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < _saved.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _SavedRow(
                        name: (_saved[i]['name'] as String?) ?? 'Place',
                        address: (_saved[i]['address'] as String?)?.trim(),
                        icon: _placeIcon(
                          (_saved[i]['name'] as String?) ?? '',
                          _saved[i]['location_type'] as String?,
                        ),
                        onTap: () => _book(
                          dropName: (_saved[i]['name'] as String?) ?? 'Place',
                          dropAddress: (_saved[i]['address'] as String?)?.trim(),
                          lat: parseCoord(_saved[i]['latitude']),
                          lng: parseCoord(_saved[i]['longitude']),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleChip extends StatelessWidget {
  const _ScheduleChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: FleetTheme.surface,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: FleetTheme.border),
      ),
      child: const Icon(Icons.schedule, size: 18, color: FleetTheme.faint),
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({
    required this.name,
    required this.address,
    required this.icon,
    required this.onTap,
  });

  final String name;
  final String? address;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: FleetTheme.elevated,
              child: Icon(icon, size: 18, color: FleetTheme.mutedFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  Text(
                    address?.isNotEmpty == true ? address! : 'Saved location',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: FleetTheme.mutedFg),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
