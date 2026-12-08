import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import '../screens/shared/profile_screen.dart';
import '../theme/fleet_theme.dart';
import '../utils/fleet_motion.dart';
import '../utils/json_num.dart';
import '../utils/when_format.dart';

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key, this.tone, this.pill = false});
  final String label;
  final String? tone;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    late Color bg;
    late Color fg;
    late Color border;
    switch (tone) {
      case 'success':
        bg = FleetTheme.success.withValues(alpha: 0.14);
        fg = FleetTheme.success;
        border = FleetTheme.success.withValues(alpha: 0.3);
      case 'warning':
        bg = FleetTheme.warning.withValues(alpha: 0.22);
        fg = FleetTheme.warningFg;
        border = FleetTheme.warning.withValues(alpha: 0.4);
      case 'danger':
        bg = FleetTheme.destructive.withValues(alpha: 0.12);
        fg = FleetTheme.destructive;
        border = FleetTheme.destructive.withValues(alpha: 0.35);
      case 'info':
        bg = FleetTheme.info.withValues(alpha: 0.14);
        fg = FleetTheme.info;
        border = FleetTheme.info.withValues(alpha: 0.3);
      case 'primary':
        bg = FleetTheme.primary;
        fg = FleetTheme.primaryFg;
        border = FleetTheme.primary;
      default:
        bg = FleetTheme.muted;
        fg = FleetTheme.mutedFg;
        border = FleetTheme.border;
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: pill ? 10 : 8, vertical: pill ? 4 : 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            margin: const EdgeInsets.only(right: 5),
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

String statusTone(String status) {
  switch (status) {
    case 'submitted':
    case 'approved':
    case 'return_pending':
      return 'warning';
    case 'assigned':
    case 'driver_assigned':
    case 'driver_confirmed':
      return 'primary';
    case 'in_progress':
    case 'passenger_picked_up':
    case 'in_transit':
    case 'passenger_dropped':
    case 'return_in_transit':
      return 'success';
    case 'heading_to_pickup':
    case 'arrived_pickup':
    case 'stop_reached':
    case 'destination_reached':
      return 'info';
    case 'completed':
      return 'neutral';
    case 'cancelled':
    case 'rejected':
    case 'breakdown':
      return 'danger';
    default:
      return 'neutral';
  }
}

String prettyStatus(String status) {
  const map = {
    'submitted': 'Pending',
    'approved': 'Approved',
    'assigned': 'Assigned',
    'in_progress': 'Active',
    'completed': 'Completed',
    'cancelled': 'Cancelled',
    'rejected': 'Rejected',
    'breakdown': 'Breakdown',
    'under_review': 'Under review',
    'driver_assigned': 'Assigned',
    'driver_confirmed': 'Confirmed',
    'heading_to_pickup': 'To pickup',
    'arrived_pickup': 'At pickup',
    'passenger_picked_up': 'Picked up',
    'in_transit': 'In transit',
    'stop_reached': 'Stop reached',
    'destination_reached': 'At drop-off',
    'passenger_dropped': 'Dropped',
    'return_pending': 'Return pending',
    'return_in_transit': 'Returning',
    'one_way': 'One-way',
    'round_trip': 'Round trip',
    'multi_stop': 'Multi-stop',
  };
  return map[status] ?? status.replaceAll('_', ' ');
}

/// Web WhenRail: weekday + date + time + days left. Full-height left rail when [stretch].
class WhenRail extends StatelessWidget {
  const WhenRail({super.key, required this.at, this.compact = true, this.stretch = false});
  final String? at;
  final bool compact;
  final bool stretch;

  @override
  Widget build(BuildContext context) {
    final d = WhenFormat.parse(at);
    final width = stretch ? 72.0 : 78.0;
    final decoration = BoxDecoration(
      color: FleetTheme.muted,
      borderRadius: stretch ? BorderRadius.zero : BorderRadius.circular(10),
      border: stretch
          ? const Border(right: BorderSide(color: FleetTheme.border))
          : Border.all(color: FleetTheme.border),
    );
    if (d == null) {
      return Container(
        width: width,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        decoration: decoration,
        child: const Text('—', textAlign: TextAlign.center, style: TextStyle(fontSize: 11)),
      );
    }
    final days = WhenFormat.daysLeft(at);
    return Container(
      width: width,
      alignment: Alignment.center,
      padding: EdgeInsets.fromLTRB(stretch ? 6 : 4, stretch ? 10 : 5, stretch ? 6 : 4, stretch ? 10 : 5),
      decoration: decoration,
      child: Column(
        mainAxisSize: stretch ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              DateFormat('EEEE').format(d),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.1,
                color: FleetTheme.primary,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              DateFormat('d MMM').format(d),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: FleetTheme.foreground, height: 1.1),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              DateFormat('h:mm a').format(d),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 10, height: 1.1, letterSpacing: -0.3),
            ),
          ),
          if (days.isNotEmpty) ...[
            const SizedBox(height: 3),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
              decoration: BoxDecoration(
                color: FleetTheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  days,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: FleetTheme.primary, height: 1.15),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Web WhenBanner — horizontal muted strip (date · time · rel pill).
class WhenBanner extends StatelessWidget {
  const WhenBanner({super.key, required this.at});
  final String? at;

  @override
  Widget build(BuildContext context) {
    final d = WhenFormat.parse(at);
    if (d == null) return const SizedBox.shrink();
    final rel = WhenFormat.relative(at);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: FleetTheme.muted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FleetTheme.border),
      ),
      child: Row(
        children: [
          Text(
            DateFormat('d MMM').format(d),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 8),
          Text(
            DateFormat('h:mm a').format(d),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: -0.2),
          ),
          if (rel.isNotEmpty) ...[
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: FleetTheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(rel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: FleetTheme.primary)),
            ),
          ],
        ],
      ),
    );
  }
}

class RouteLineText extends StatelessWidget {
  const RouteLineText(this.line, {super.key, this.style});
  final String? line;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (line == null || line!.isEmpty) return const SizedBox.shrink();
    return Text(
      line!,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: style ??
          const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.35, color: FleetTheme.foreground),
    );
  }
}

/// Web RouteFlow — each stop wraps; focus shows “· now”.
class RouteFlow extends StatelessWidget {
  const RouteFlow({super.key, required this.points, this.focusIndex});
  final List<Map<String, dynamic>> points;
  final int? focusIndex;

  @override
  Widget build(BuildContext context) {
    final sorted = [...points]..sort((a, b) {
        final as = parseIntOr(a['sequence']);
        final bs = parseIntOr(b['sequence']);
        return as.compareTo(bs);
      });
    final names = sorted
        .map((p) => (p['name'] as String?)?.trim() ?? '')
        .where((n) => n.isNotEmpty)
        .toList();
    if (names.isEmpty) return const SizedBox.shrink();

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < names.length; i++) ...[
          if (i > 0)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text('→', style: TextStyle(color: FleetTheme.mutedFg, fontWeight: FontWeight.w700)),
            ),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: names[i],
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: focusIndex == i ? FleetTheme.foreground : FleetTheme.foreground,
                    decoration: focusIndex == i ? TextDecoration.underline : null,
                  ),
                ),
                if (focusIndex == i)
                  const TextSpan(
                    text: ' · now',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: FleetTheme.mutedFg),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class OpsCard extends StatelessWidget {
  const OpsCard({
    super.key,
    required this.child,
    this.onTap,
    this.footer,
    this.leading,
    this.emphasize = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Widget? footer;
  final Widget? leading;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final body = leading == null
        ? Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
            child: child,
          )
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                leading!,
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
                    child: child,
                  ),
                ),
              ],
            ),
          );

    return Container(
      decoration: BoxDecoration(
        color: FleetTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: emphasize ? FleetTheme.foreground : FleetTheme.border,
          width: emphasize ? 1.5 : 1,
        ),
        boxShadow: FleetTheme.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: body,
            ),
          ),
          ?footer,
        ],
      ),
    );
  }
}

class PlanRideTopBar extends StatelessWidget implements PreferredSizeWidget {
  const PlanRideTopBar({
    super.key,
    required this.title,
    required this.onBack,
    this.showAccount = true,
  });

  final String title;
  final VoidCallback onBack;
  final bool showAccount;

  @override
  Size get preferredSize => const Size.fromHeight(52);

  void _openProfile(BuildContext context) {
    fleetPush(
      context,
      Scaffold(
        backgroundColor: FleetTheme.background,
        appBar: AppBar(title: const Text('Profile')),
        body: const ProfileScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FleetTheme.background,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Material(
                  color: FleetTheme.surface,
                  shape: const CircleBorder(),
                  elevation: 0,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onBack,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: FleetTheme.border),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
                        ],
                      ),
                      child: const Icon(Icons.arrow_back, size: 20),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, letterSpacing: -0.15),
                ),
              ),
              if (showAccount)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    tooltip: 'Account',
                    onPressed: () => _openProfile(context),
                    style: IconButton.styleFrom(
                      backgroundColor: FleetTheme.surface,
                      side: const BorderSide(color: FleetTheme.border),
                    ),
                    icon: const Icon(Icons.person_outline),
                  ),
                )
              else
                const SizedBox(width: 50),
            ],
          ),
        ),
      ),
    );
  }
}

class DriverCtaButton extends StatelessWidget {
  const DriverCtaButton({
    super.key,
    required this.label,
    required this.kind,
    required this.onPressed,
    this.busy = false,
    this.squareCorners = true,
  });

  final String label;
  final String kind; // accept | start | end
  final VoidCallback? onPressed;
  final bool busy;
  final bool squareCorners;

  @override
  Widget build(BuildContext context) {
    final Color bg = switch (kind) {
      'end' => FleetTheme.destructive,
      'start' => FleetTheme.startRide,
      _ => FleetTheme.primary,
    };
    return Material(
      color: bg,
      child: InkWell(
        onTap: busy ? null : onPressed,
        child: Container(
          height: squareCorners ? 48 : 52,
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white, width: 1),
          ),
          child: Center(
            child: Text(
              busy ? '…' : label,
              style: const TextStyle(
                color: FleetTheme.primaryFg,
                fontWeight: FontWeight.w800,
                fontSize: 15,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plan-ride pill (time / pax / trip type).
class PlanPill extends StatelessWidget {
  const PlanPill({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FleetTheme.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: FleetTheme.border),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: FleetTheme.mutedFg),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(width: 2),
              const Icon(Icons.expand_more, size: 16, color: FleetTheme.mutedFg),
            ],
          ),
        ),
      ),
    );
  }
}

class CallBar extends StatelessWidget {
  const CallBar({super.key, required this.name, required this.phone, required this.onTap});
  final String name;
  final String phone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FleetTheme.primary,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white, width: 1),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.phone, size: 16, color: FleetTheme.primaryFg),
              const SizedBox(width: 8),
              Text(
                'Call ${name.split(' ').first}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: FleetTheme.primaryFg),
              ),
              const Spacer(),
              Text(
                phone,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: FleetTheme.primaryFg.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft map-style illustration — same undraw SVG as web employee home.
class RideMapIllustration extends StatelessWidget {
  const RideMapIllustration({super.key, this.height = 152});
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF4F4F4), Color(0xFFEEEEEE)],
        ),
      ),
      child: SvgPicture.asset(
        'assets/svgs/undraw_order-ride_4gaq.svg',
        fit: BoxFit.contain,
      ),
    );
  }
}

/// Compact Pending / Live / Completed tabs matching web list-toolbar.
class ListStatusTabs extends StatelessWidget {
  const ListStatusTabs({
    super.key,
    required this.value,
    required this.onChanged,
    required this.pendingCount,
    required this.liveCount,
    required this.completedCount,
  });

  final String value; // pending | live | completed
  final ValueChanged<String> onChanged;
  final int pendingCount;
  final int liveCount;
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    Widget tab(String key, String label, int count) {
      final on = value == key;
      return Expanded(
        child: Material(
          color: on ? FleetTheme.primary.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => onChanged(key),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: on ? FleetTheme.primary : FleetTheme.mutedFg,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: on
                          ? FleetTheme.primary.withValues(alpha: 0.18)
                          : FleetTheme.mutedFg.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: on ? FleetTheme.primary : FleetTheme.mutedFg,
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

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: FleetTheme.muted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: FleetTheme.border),
      ),
      child: Row(
        children: [
          tab('pending', 'Pending', pendingCount),
          tab('live', 'Live', liveCount),
          tab('completed', 'Done', completedCount),
        ],
      ),
    );
  }
}
