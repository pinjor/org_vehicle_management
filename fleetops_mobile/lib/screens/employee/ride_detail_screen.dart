import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../state/fleet_state.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/json_num.dart';
import '../../utils/phone.dart';
import '../../widgets/common.dart';
import '../../widgets/fleet_map.dart';

class RideDetailScreen extends StatefulWidget {
  const RideDetailScreen({super.key, required this.requestId});
  final String requestId;

  @override
  State<RideDetailScreen> createState() => _RideDetailScreenState();
}

class _RideDetailScreenState extends State<RideDetailScreen> {
  Map<String, dynamic>? _request;
  List<Map<String, dynamic>> _points = [];
  String? _tripId;
  String? _tripStatus;
  LatLng? _live;
  List<LatLng> _trail = [];
  bool _loading = true;
  String? _error;
  bool _cancelling = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context.read<FleetRepository>().requestDetail(widget.requestId);
      final req = data['request'];
      final pts = data['points'];
      String? tripId;
      String? tripStatus;
      if (req is Map) {
        final trips = req['trips'];
        if (trips is List && trips.isNotEmpty && trips.first is Map) {
          tripId = trips.first['id'] as String?;
          tripStatus = trips.first['status'] as String?;
        } else if (trips is Map) {
          tripId = trips['id'] as String?;
          tripStatus = trips['status'] as String?;
        }
      }
      setState(() {
        _request = req is Map ? Map<String, dynamic>.from(req) : null;
        _points = pts is List
            ? pts.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
            : [];
        _tripId = tripId;
        _tripStatus = tripStatus;
      });
      _startLive();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startLive() {
    _poll?.cancel();
    final live = _tripId != null &&
        _tripStatus != null &&
        !const {'completed', 'cancelled', 'breakdown'}.contains(_tripStatus);
    if (!live) return;
    _refreshLoc();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _refreshLoc());
  }

  Future<void> _refreshLoc() async {
    final id = _tripId;
    if (id == null || !mounted) return;
    try {
      final data = await context.read<FleetRepository>().tripLocation(id);
      final lat = parseCoord(data['latitude']);
      final lng = parseCoord(data['longitude']);
      final trailRaw = data['trail'];
      final trail = <LatLng>[];
      if (trailRaw is List) {
        for (final p in trailRaw.reversed) {
          if (p is Map) {
            final a = parseCoord(p['lat']) ?? parseCoord(p['latitude']);
            final b = parseCoord(p['lng']) ?? parseCoord(p['longitude']);
            if (a != null && b != null) trail.add(LatLng(a, b));
          }
        }
      }
      if (!mounted) return;
      setState(() {
        if (lat != null && lng != null) _live = LatLng(lat, lng);
        _trail = trail;
      });
    } catch (_) {}
  }

  Future<void> _cancel() async {
    setState(() => _cancelling = true);
    try {
      await context.read<FleetRepository>().cancelRequest(widget.requestId);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _request;
    final drivers = r?['drivers'] is Map ? Map<String, dynamic>.from(r!['drivers'] as Map) : null;
    final vehicles = r?['vehicles'] is Map ? Map<String, dynamic>.from(r!['vehicles'] as Map) : null;
    final status = r?['status'] as String? ?? '';
    final ended = const {'completed', 'cancelled', 'rejected', 'in_progress'}.contains(status);
    final tripLive = _tripStatus != null &&
        !const {'completed', 'cancelled', 'breakdown'}.contains(_tripStatus);
    final canCancel = !ended && !tripLive && const {'submitted', 'approved', 'assigned'}.contains(status);
    final assigned = drivers != null || vehicles != null;
    final driverPhone = (drivers?['phone'] as String?)?.trim();
    final waiting = const {'submitted', 'approved'}.contains(status) && !assigned;
    final pts = _points.isNotEmpty
        ? _points
        : ((r?['request_route_points'] as List?)
                ?.whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList() ??
            []);
    final mapPts = pts
        .map(
          (p) => (
            name: (p['name'] as String?) ?? '',
            lat: parseCoord(p['latitude']),
            lng: parseCoord(p['longitude']),
            type: p['point_type'] as String?,
          ),
        )
        .toList();
    final hasMap = mapPts.any((p) => p.lat != null && p.lng != null) || _live != null;

    return Scaffold(
      backgroundColor: FleetTheme.background,
      appBar: PlanRideTopBar(title: 'Your ride', onBack: () => Navigator.pop(context)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : r == null
                  ? const Center(child: Text('Not found'))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                      children: [
                        if (hasMap) ...[
                          FleetMap(
                            height: 200,
                            points: mapPts,
                            livePosition: _live,
                            trail: _trail,
                            markerLabel: _live != null ? 'Live' : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            StatusChip(prettyStatus(status), tone: statusTone(status), pill: true),
                            if (tripLive)
                              const StatusChip('Live', tone: 'info', pill: true),
                            StatusChip(
                              '${parseIntOr(r['passenger_count'], 1)} pax',
                              tone: 'neutral',
                              pill: true,
                            ),
                            if ((r['trip_type'] as String?)?.isNotEmpty == true)
                              StatusChip(
                                prettyStatus(r['trip_type'] as String),
                                tone: 'primary',
                                pill: true,
                              ),
                            Text(
                              (r['reference'] as String?) ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: FleetTheme.mutedFg,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        WhenBanner(at: r['pickup_at'] as String?),
                        const SizedBox(height: 14),
                        _section(
                          label: assigned ? 'Your car' : 'Assignment',
                          child: assigned
                              ? Column(
                                  children: [
                                    _party(
                                      Icons.person_outline,
                                      (drivers?['full_name'] as String?) ?? '—',
                                      driverPhone != null && driverPhone.isNotEmpty
                                          ? formatBdPhone(driverPhone)
                                          : 'Driver',
                                    ),
                                    const SizedBox(height: 10),
                                    _party(
                                      Icons.directions_car_outlined,
                                      (vehicles?['name'] as String?) ?? '—',
                                      (vehicles?['registration_number'] as String?) ?? 'Vehicle',
                                    ),
                                  ],
                                )
                              : Text(
                                  waiting ? "Waiting — we'll update you soon." : 'Waiting.',
                                  style: const TextStyle(color: FleetTheme.mutedFg, fontWeight: FontWeight.w600),
                                ),
                        ),
                        if (assigned && driverPhone != null && driverPhone.isNotEmpty && !ended) ...[
                          const SizedBox(height: 10),
                          CallBar(
                            name: (drivers?['full_name'] as String?) ?? 'Driver',
                            phone: formatBdPhone(driverPhone),
                            onTap: () => launchUrl(Uri(scheme: 'tel', path: driverPhone)),
                          ),
                        ],
                        const SizedBox(height: 14),
                        _section(
                          label: 'Route',
                          child: pts.isEmpty
                              ? const Text('No route points.', style: TextStyle(color: FleetTheme.mutedFg))
                              : RouteFlow(points: pts),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          [
                            if ((r['purpose'] as String?)?.trim().isNotEmpty == true) r['purpose'],
                            '${parseIntOr(r['passenger_count'], 1)} ${parseIntOr(r['passenger_count'], 1) == 1 ? 'passenger' : 'passengers'}',
                          ].whereType<String>().join(' · '),
                          style: const TextStyle(color: FleetTheme.mutedFg, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
      bottomNavigationBar: (canCancel && !_loading && r != null)
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: OutlinedButton(
                  onPressed: _cancelling ? null : _cancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: FleetTheme.destructive,
                    side: const BorderSide(color: FleetTheme.destructive),
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: FleetTheme.surface,
                  ),
                  child: Text(_cancelling ? 'Cancelling…' : 'Cancel request'),
                ),
              ),
            )
          : null,
    );
  }

  Widget _section({required String label, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FleetTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FleetTheme.border, width: 1.5),
        boxShadow: FleetTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5, color: FleetTheme.mutedFg),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _party(IconData icon, String name, String sub) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: FleetTheme.elevated, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(sub, style: const TextStyle(fontSize: 12, color: FleetTheme.mutedFg, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}
