import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../state/auth_state.dart';
import '../../state/fleet_state.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/mobile.dart';
import '../../utils/osm.dart';
import '../../utils/phone.dart';
import '../../widgets/common.dart';
import '../../widgets/fleet_map.dart';

class BookRideScreen extends StatefulWidget {
  const BookRideScreen({
    super.key,
    this.initialDropName,
    this.initialDropAddress,
    this.initialDropLat,
    this.initialDropLng,
  });

  final String? initialDropName;
  final String? initialDropAddress;
  final double? initialDropLat;
  final double? initialDropLng;

  @override
  State<BookRideScreen> createState() => _BookRideScreenState();
}

class _StopDraft {
  _StopDraft() : controller = TextEditingController();
  final TextEditingController controller;
  double? lat;
  double? lng;

  void dispose() => controller.dispose();
}

class _BookRideScreenState extends State<BookRideScreen> {
  final _purpose = TextEditingController();
  final _pickupCtrl = TextEditingController();
  final _dropCtrl = TextEditingController();
  double? _pickupLat;
  double? _pickupLng;
  double? _dropLat;
  double? _dropLng;
  final _stops = <_StopDraft>[];

  DateTime _when = DateTime.now().add(const Duration(hours: 1));
  int _pax = 1;
  String _tripType = 'one_way';
  bool _busy = false;
  bool _locating = false;
  List<Map<String, dynamic>> _saved = [];
  List<NominatimPlace> _searchHits = [];
  bool _searching = false;
  String? _focus;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    if (widget.initialDropName != null) {
      _dropCtrl.text = widget.initialDropName!;
      _dropLat = widget.initialDropLat;
      _dropLng = widget.initialDropLng;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        final locs = await context.read<FleetRepository>().locations();
        if (mounted) setState(() => _saved = locs);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _purpose.dispose();
    _pickupCtrl.dispose();
    _dropCtrl.dispose();
    for (final s in _stops) {
      s.dispose();
    }
    super.dispose();
  }

  String _localIso(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}T${two(d.hour)}:${two(d.minute)}:00';
  }

  String _whenLabel() {
    final now = DateTime.now();
    final diffMin = _when.difference(now).inMinutes;
    if (diffMin >= -5 && diffMin <= 45) return 'Pickup soon';
    return '${MaterialLocalizations.of(context).formatMediumDate(_when)} · ${TimeOfDay.fromDateTime(_when).format(context)}';
  }

  void _onTyped(String focusKey, String v) {
    setState(() => _focus = focusKey);
    if (focusKey == 'pickup') {
      _pickupLat = null;
      _pickupLng = null;
    } else if (focusKey == 'drop') {
      _dropLat = null;
      _dropLng = null;
    } else if (focusKey.startsWith('stop-')) {
      final i = int.tryParse(focusKey.substring(5));
      if (i != null && i < _stops.length) {
        _stops[i].lat = null;
        _stops[i].lng = null;
      }
    }
    _debounce?.cancel();
    if (v.trim().length < 2) {
      setState(() {
        _searchHits = [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final rows = await context.read<FleetRepository>().searchPlaces(v.trim());
        if (!mounted) return;
        setState(() {
          _searchHits = rows.map(NominatimPlace.fromJson).toList();
          _searching = false;
        });
      } catch (_) {
        if (mounted) setState(() => _searching = false);
      }
    });
  }

  void _applyPlace({required String name, required String address, double? lat, double? lng}) {
    final key = _focus ?? 'drop';
    setState(() {
      if (key == 'pickup') {
        _pickupCtrl.text = name;
        _pickupLat = lat;
        _pickupLng = lng;
      } else if (key == 'drop') {
        _dropCtrl.text = name;
        _dropLat = lat;
        _dropLng = lng;
      } else if (key.startsWith('stop-')) {
        final i = int.tryParse(key.substring(5));
        if (i != null && i < _stops.length) {
          _stops[i].controller.text = name;
          _stops[i].lat = lat;
          _stops[i].lng = lng;
        }
      }
      _searchHits = [];
      _focus = null;
    });
  }

  /// Saved places = destinations (same as home shortcuts). Stops keep focus target.
  void _applySavedPlace({required String name, required String address, double? lat, double? lng}) {
    final stopFocus = _focus != null && _focus!.startsWith('stop-') ? _focus : null;
    setState(() {
      if (stopFocus != null) {
        final i = int.tryParse(stopFocus.substring(5));
        if (i != null && i < _stops.length) {
          _stops[i].controller.text = name;
          _stops[i].lat = lat;
          _stops[i].lng = lng;
        }
      } else {
        _dropCtrl.text = name;
        _dropLat = lat;
        _dropLng = lng;
      }
      _searchHits = [];
      _focus = null;
    });
  }

  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _focus = 'pickup';
    });
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permission needed')));
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      final label = await context.read<FleetRepository>().reverseGeocode(pos.latitude, pos.longitude);
      if (!mounted) return;
      final name = label?.split(',').first.trim() ?? 'Current location';
      _applyPlace(name: name, address: label ?? name, lat: pos.latitude, lng: pos.longitude);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openMapPicker() async {
    setState(() => _focus ??= 'drop');
    LatLng draft = osmDhaka;
    if (_focus == 'pickup' && _pickupLat != null && _pickupLng != null) {
      draft = LatLng(_pickupLat!, _pickupLng!);
    } else if (_focus == 'drop' && _dropLat != null && _dropLng != null) {
      draft = LatLng(_dropLat!, _dropLng!);
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FleetTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return SizedBox(
              height: MediaQuery.sizeOf(ctx).height * 0.72,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Text('Drop pin on map', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  ),
                  Expanded(
                    child: FleetMap(
                      height: double.infinity,
                      livePosition: draft,
                      markerLabel: 'Tap to move pin',
                      onTap: (ll) => setModal(() => draft = ll),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + MediaQuery.paddingOf(ctx).bottom),
                    child: FilledButton(
                      onPressed: () async {
                        final repo = context.read<FleetRepository>();
                        final label = await repo.reverseGeocode(draft.latitude, draft.longitude);
                        final name = label?.split(',').first.trim() ?? 'Pinned place';
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _applyPlace(name: name, address: label ?? name, lat: draft.latitude, lng: draft.longitude);
                      },
                      child: const Text('Use this place'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openWhenSheet() async {
    DateTime draft = _when;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: FleetTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.paddingOf(ctx).bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('When', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: ctx,
                              initialDate: draft,
                              firstDate: DateTime.now().subtract(const Duration(days: 1)),
                              lastDate: DateTime.now().add(const Duration(days: 90)),
                            );
                            if (d != null) {
                              setModal(() => draft = DateTime(d.year, d.month, d.day, draft.hour, draft.minute));
                            }
                          },
                          child: Text(MaterialLocalizations.of(ctx).formatMediumDate(draft)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final t = await showTimePicker(context: ctx, initialTime: TimeOfDay.fromDateTime(draft));
                            if (t != null) {
                              setModal(() => draft = DateTime(draft.year, draft.month, draft.day, t.hour, t.minute));
                            }
                          },
                          child: Text(TimeOfDay.fromDateTime(draft).format(ctx)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      setState(() => _when = draft);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openPaxSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: FleetTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.paddingOf(ctx).bottom),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var n = 1; n <= 8; n++)
              ChoiceChip(
                label: Text('$n'),
                selected: _pax == n,
                onSelected: (_) {
                  setState(() => _pax = n);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openTripSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: FleetTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final e in const [('one_way', 'One way'), ('round_trip', 'Round trip')])
            ListTile(
              title: Text(e.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
              trailing: _tripType == e.$1 ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _tripType = e.$1);
                Navigator.pop(ctx);
              },
            ),
          SizedBox(height: MediaQuery.paddingOf(ctx).bottom + 8),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _point(
    FleetRepository repo,
    String name,
    String type,
    double? lat,
    double? lng,
  ) async {
    var outLat = lat;
    var outLng = lng;
    var outName = name.trim();
    var address = outName;
    if ((outLat == null || outLng == null) && outName.isNotEmpty) {
      final hits = await repo.searchPlaces(outName, limit: 1);
      if (hits.isNotEmpty) {
        final p = NominatimPlace.fromJson(hits.first);
        outLat = p.lat;
        outLng = p.lng;
        outName = p.shortName;
        address = p.displayName;
      }
    }
    return {
      'name': outName,
      'address': address,
      'latitude': outLat,
      'longitude': outLng,
      'point_type': type,
    };
  }

  Future<void> _submit() async {
    final auth = context.read<AuthState>();
    final repo = context.read<FleetRepository>();
    final user = auth.user;
    if (user == null) return;
    if (_pickupCtrl.text.trim().isEmpty || _dropCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pickup and drop required')));
      return;
    }
    final phone = normalizeBdPhone(user.phone ?? '') ?? user.phone;
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add phone on profile first')));
      return;
    }
    setState(() => _busy = true);
    try {
      final points = <Map<String, dynamic>>[
        await _point(repo, _pickupCtrl.text, 'pickup', _pickupLat, _pickupLng),
        for (final s in _stops)
          if (s.controller.text.trim().isNotEmpty) await _point(repo, s.controller.text, 'stop', s.lat, s.lng),
        await _point(repo, _dropCtrl.text, 'destination', _dropLat, _dropLng),
      ];
      final end = _when.add(const Duration(hours: 2));
      await repo.createRequest({
        'requesterId': user.id,
        'requesterName': user.fullName,
        'requesterPhone': phone,
        'departmentId': null,
        'costCenter': '',
        'purpose': _purpose.text.trim().isEmpty ? 'Official travel' : _purpose.text.trim(),
        'tripType': _tripType,
        'priority': 'normal',
        'requestedCategory': null,
        'passengerCount': _pax,
        'pickupAt': _localIso(_when),
        'expectedEndAt': _localIso(end),
        'journeyDate':
            '${_when.year}-${_when.month.toString().padLeft(2, '0')}-${_when.day.toString().padLeft(2, '0')}',
        'isRoundTrip': _tripType == 'round_trip',
        'returnPickupAt': null,
        'returnExpectedEndAt': null,
        'requiresAc': true,
        'specialRequirements': '',
        'remarks': '',
        'points': points,
        'passengers': [],
      });
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tripLabel = _tripType == 'round_trip' ? 'Round trip' : 'One way';
    final filter = (_focus == 'pickup'
            ? _pickupCtrl.text
            : _focus == 'drop'
                ? _dropCtrl.text
                : (_focus != null && _focus!.startsWith('stop-')
                    ? _stops[int.parse(_focus!.substring(5))].controller.text
                    : ''))
        .trim()
        .toLowerCase();

    // Saved places always fill drop (unless editing a stop) — don't filter by pickup text.
    final savedFilter = (_focus == 'drop' || (_focus?.startsWith('stop-') ?? false)) ? filter : '';

    final savedSug = _saved.where((l) {
      if (savedFilter.isEmpty) return true;
      final name = ((l['name'] as String?) ?? '').toLowerCase();
      final addr = ((l['address'] as String?) ?? '').toLowerCase();
      return name.contains(savedFilter) || addr.contains(savedFilter);
    }).take(6).toList();

    final mapPoints = <({String name, double? lat, double? lng, String? type})>[
      if (_pickupLat != null && _pickupLng != null)
        (name: _pickupCtrl.text, lat: _pickupLat, lng: _pickupLng, type: 'pickup'),
      for (final s in _stops)
        if (s.lat != null && s.lng != null) (name: s.controller.text, lat: s.lat, lng: s.lng, type: 'stop'),
      if (_dropLat != null && _dropLng != null) (name: _dropCtrl.text, lat: _dropLat, lng: _dropLng, type: 'destination'),
    ];

    return Scaffold(
      backgroundColor: FleetTheme.background,
      resizeToAvoidBottomInset: true,
      appBar: PlanRideTopBar(title: 'Plan your ride', onBack: () => Navigator.pop(context)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 120 + MediaQuery.viewInsetsOf(context).bottom),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                PlanPill(icon: Icons.schedule, label: _whenLabel(), onTap: _openWhenSheet),
                const SizedBox(width: 8),
                PlanPill(icon: Icons.people_outline, label: '$_pax', onTap: _openPaxSheet),
                const SizedBox(width: 8),
                PlanPill(icon: Icons.swap_horiz, label: tripLabel, onTap: _openTripSheet),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: FleetTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: FleetTheme.foreground, width: 1.5),
            ),
            padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
            child: Column(
              children: [
                _row(
                  tone: FleetTheme.primary,
                  controller: _pickupCtrl,
                  hint: 'Pickup',
                  focusKey: 'pickup',
                  trailing: IconButton(
                    onPressed: _locating ? null : _useMyLocation,
                    icon: _locating
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.my_location, size: 18),
                  ),
                ),
                for (var i = 0; i < _stops.length; i++) ...[
                  const Divider(height: 1),
                  _row(
                    tone: FleetTheme.faint,
                    controller: _stops[i].controller,
                    hint: 'Stop ${i + 1}',
                    focusKey: 'stop-$i',
                    trailing: IconButton(
                      onPressed: () => setState(() {
                        _stops[i].dispose();
                        _stops.removeAt(i);
                      }),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ],
                const Divider(height: 1),
                _row(
                  tone: FleetTheme.destructive,
                  controller: _dropCtrl,
                  hint: 'Drop-off',
                  focusKey: 'drop',
                  trailing: IconButton(
                    onPressed: () {
                      setState(() => _focus = 'drop');
                      _openMapPicker();
                    },
                    icon: const Icon(Icons.map_outlined, size: 18),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _stops.add(_StopDraft())),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add stop'),
                  ),
                ),
              ],
            ),
          ),
          if (_focus != null) ...[
            const SizedBox(height: 12),
            if (_searching) const LinearProgressIndicator(minHeight: 2),
            if (savedSug.isNotEmpty) ...[
              const Text('Saved places', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
              ...savedSug.map((loc) {
                final name = (loc['name'] as String?) ?? 'Place';
                final addr = (loc['address'] as String?) ?? '';
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.star_outline),
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  subtitle: addr.isEmpty ? null : Text(addr, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => _applySavedPlace(
                    name: name,
                    address: addr.isEmpty ? name : addr,
                    lat: parseCoord(loc['latitude']),
                    lng: parseCoord(loc['longitude']),
                  ),
                );
              }),
            ],
            if (_searchHits.isNotEmpty) ...[
              const Text('Search results', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
              ..._searchHits.map(
                (p) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(p.shortName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  subtitle: Text(p.displayName, maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: () => _applyPlace(name: p.shortName, address: p.displayName, lat: p.lat, lng: p.lng),
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          const Text('Purpose (optional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
          const SizedBox(height: 6),
          TextField(
            controller: _purpose,
            decoration: const InputDecoration(hintText: 'e.g. Client visit', fillColor: FleetTheme.searchFill),
          ),
          if (mapPoints.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Route preview', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 8),
            FleetMap(height: MobileLayout.heroHeight(context, preferred: 180), points: mapPoints, interactive: false),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: FleetTheme.foreground,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_busy ? '…' : 'Request vehicle'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row({
    required Color tone,
    required TextEditingController controller,
    required String hint,
    required String focusKey,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: tone, shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            onTap: () => setState(() => _focus = focusKey),
            onChanged: (v) => _onTyped(focusKey, v),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            decoration: InputDecoration(
              hintText: hint,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              hintStyle: const TextStyle(color: FleetTheme.faint, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
