import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_state.dart';
import '../../state/fleet_state.dart';
import '../../state/shell_tab.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/mobile.dart';
import '../../utils/phone.dart';
import '../../widgets/common.dart';
import '../employee/book_ride_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _driver;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthState>();
    final repo = context.read<FleetRepository>();
    try {
      final p = await repo.profile();
      Map<String, dynamic>? d;
      final driverId = auth.user?.driverId;
      if (driverId != null) d = await repo.driver(driverId);
      if (mounted) {
        setState(() {
          _profile = p;
          _driver = d;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final user = auth.user;
    final driverShell = auth.useDriverShell;
    final name = (_profile?['full_name'] as String?) ?? user?.fullName ?? '—';
    final phone = (_profile?['phone'] as String?) ?? (_driver?['phone'] as String?) ?? user?.phone;
    final code = driverShell
        ? (_driver?['driver_code'] as String?)
        : (_profile?['employee_code'] as String?);
    final dept = _profile?['department_name'] as String?;
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'U';

    final roleLabel = user?.isDispatcher == true
        ? 'Admin'
        : driverShell
            ? 'Driver'
            : 'Employee';
    final roleTone = user?.isDispatcher == true
        ? 'warning'
        : driverShell
            ? 'info'
            : 'success';

    return ListView(
      padding: MobileLayout.pagePadding(context, bottomExtra: 32),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: FleetTheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: FleetTheme.primary.withValues(alpha: 0.28), width: 1.5),
            boxShadow: FleetTheme.cardShadow,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: FleetTheme.primary,
                foregroundColor: FleetTheme.primaryFg,
                child: Text(initial, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (phone != null && phone.isNotEmpty) formatBdPhone(phone) else 'No phone',
                        if (code != null && code.isNotEmpty) code,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: FleetTheme.mutedFg, fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                    if (dept != null && !driverShell)
                      Text(
                        dept,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: FleetTheme.mutedFg, fontSize: 12),
                      ),
                    if (driverShell && _driver?['current_status'] != null)
                      Text(
                        (_driver!['current_status'] as String).replaceAll('_', ' '),
                        style: const TextStyle(color: FleetTheme.mutedFg, fontSize: 12),
                      ),
                  ],
                ),
              ),
              StatusChip(roleLabel, tone: roleTone, pill: true),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _shortcut(
                icon: driverShell ? Icons.home_outlined : Icons.add,
                label: driverShell ? 'Home' : 'New request',
                primary: true,
                onTap: () {
                  if (driverShell) {
                    context.read<ShellTabController>().go(0);
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  } else {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookRideScreen()));
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _shortcut(
                icon: Icons.schedule_outlined,
                label: 'My trips',
                primary: false,
                onTap: () {
                  context.read<ShellTabController>().go(1);
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          _panel(
            title: 'Account details',
            desc: driverShell ? 'Managed by fleet admin — view only' : 'Managed by HR — view only',
            children: [
              _row('Full name', name),
              _row('Mobile', phone != null && phone.isNotEmpty ? formatBdPhone(phone) : '—'),
              if (!driverShell) ...[
                _row('Employee code', code ?? '—'),
                _row('Department', dept ?? '—'),
              ] else ...[
                _row('Driver code', code ?? '—'),
                _row(
                  'Licence',
                  [
                    _driver?['license_number'],
                    if (_driver?['license_type'] != null) _driver!['license_type'],
                  ].whereType<String>().join(' · ').ifEmpty('—'),
                ),
                _row('Licence expiry', (_driver?['license_expiry'] as String?)?.split('T').first ?? '—'),
                _row('Shift', (_driver?['shift'] as String?) ?? '—'),
                _row('Status', (_driver?['current_status'] as String?)?.replaceAll('_', ' ') ?? '—'),
                if (_driver?['primary_vehicle_category'] != null)
                  _row('Categories', (_driver!['primary_vehicle_category'] as String).replaceAll('_', ' ')),
              ],
            ],
          ),
        const SizedBox(height: 20),
        TextButton(
          onPressed: () => auth.logout(),
          style: TextButton.styleFrom(
            foregroundColor: FleetTheme.mutedFg,
            minimumSize: const Size.fromHeight(48),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout, size: 16),
              SizedBox(width: 8),
              Text('Sign out', style: TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _shortcut({
    required IconData icon,
    required String label,
    required bool primary,
    required VoidCallback onTap,
  }) {
    return Material(
      color: primary ? FleetTheme.primary : FleetTheme.elevated,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 40,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: primary ? FleetTheme.primaryFg : FleetTheme.foreground),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: primary ? FleetTheme.primaryFg : FleetTheme.foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _panel({required String title, required String desc, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: FleetTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FleetTheme.border),
        boxShadow: FleetTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const SizedBox(height: 2),
          Text(desc, style: const TextStyle(fontSize: 12, color: FleetTheme.mutedFg, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FleetTheme.mutedFg)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
        ],
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
