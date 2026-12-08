import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/models.dart';
import '../../state/auth_state.dart';
import '../../state/fleet_state.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/driver_cta.dart';
import '../../utils/phone.dart';
import '../../widgets/common.dart';

class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({super.key, required this.tripId});
  final String tripId;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  Timer? _ping;
  DateTime _lastPing = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startGps());
  }

  @override
  void dispose() {
    _ping?.cancel();
    super.dispose();
  }

  Future<void> _startGps() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      await _sendPing(pos.latitude, pos.longitude);
      _ping = Timer.periodic(const Duration(seconds: 5), (_) async {
        try {
          final p = await Geolocator.getCurrentPosition();
          if (!mounted) return;
          await _sendPing(p.latitude, p.longitude);
        } catch (_) {}
      });
    } catch (_) {}
  }

  Future<void> _sendPing(double lat, double lng) async {
    if (DateTime.now().difference(_lastPing).inSeconds < 5) return;
    _lastPing = DateTime.now();
    try {
      await context.read<FleetRepository>().pingTripLocation(widget.tripId, lat, lng);
    } catch (_) {}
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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(cta.label)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<DriverTripsController>();
    TripRecord? found;
    for (final t in trips.items) {
      if (t.id == widget.tripId) {
        found = t;
        break;
      }
    }
    final cta = found == null ? null : simplifiedDriverCta(found.status);
    final active = found != null && !const {'completed', 'cancelled', 'breakdown'}.contains(found.status);
    final points = found?.routePoints ?? const [];
    final paxName = found?.requesterName?.trim().isNotEmpty == true ? found!.requesterName! : null;
    final phone = found?.requesterPhone?.trim();
    final plate = found?.vehicles?['registration_number'] as String? ?? found?.vehicles?['name'] as String?;
    final pax = found?.passengerCount;
    final focus = found?.currentStopIndex;
    final next = points.isEmpty
        ? null
        : (focus != null && focus < points.length ? points[focus] : points.first);

    Widget? stickyCta;
    if (found != null && active && cta != null) {
      stickyCta = DriverCtaButton(
        label: cta.label,
        kind: cta.kind.name,
        busy: trips.advancing,
        squareCorners: true,
        onPressed: () => _advance(found!, cta),
      );
    }

    return Scaffold(
      backgroundColor: FleetTheme.background,
      appBar: PlanRideTopBar(title: 'Trip details', onBack: () => Navigator.pop(context)),
      body: trips.loading && found == null
          ? const Center(child: CircularProgressIndicator())
          : found == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Trip not found', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(prettyStatus(found.status), tone: statusTone(found.status), pill: true),
                          if (active) const StatusChip('Live', tone: 'info', pill: true),
                          if (pax != null) StatusChip('$pax pax', tone: 'neutral', pill: true),
                          Text(
                            found.reference,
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
                      WhenBanner(at: found.pickupAt ?? found.createdAt),
                      if (points.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: FleetTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: FleetTheme.border, width: 1.5),
                          ),
                          child: RouteFlow(points: points, focusIndex: focus),
                        ),
                      ],
                      if (next != null && active) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: FleetTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: FleetTheme.primary.withValues(alpha: 0.35), width: 1.5),
                            boxShadow: FleetTheme.cardShadow,
                          ),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                radius: 22,
                                backgroundColor: FleetTheme.primary,
                                child: Icon(Icons.navigation, color: FleetTheme.primaryFg, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (next['point_type'] as String?) == 'destination'
                                          ? 'Final drop'
                                          : (next['point_type'] as String?) == 'pickup'
                                              ? 'Pickup'
                                              : 'Next stop',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: FleetTheme.mutedFg),
                                    ),
                                    Text(
                                      (next['name'] as String?) ?? '—',
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (paxName != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: FleetTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: FleetTheme.border, width: 1.5),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Passenger${pax != null ? ' · $pax' : ''}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: FleetTheme.mutedFg),
                              ),
                              const SizedBox(height: 8),
                              Text(paxName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                              if (phone == null || phone.isEmpty)
                                const Text('No phone', style: TextStyle(color: FleetTheme.mutedFg, fontSize: 13)),
                            ],
                          ),
                        ),
                        if (active && phone != null && phone.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          CallBar(
                            name: paxName,
                            phone: formatBdPhone(phone),
                            onTap: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                          ),
                        ],
                      ],
                      if (plate != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          plate,
                          style: const TextStyle(color: FleetTheme.mutedFg, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                ),
      bottomNavigationBar: stickyCta == null ? null : SafeArea(top: false, child: stickyCta),
    );
  }
}
