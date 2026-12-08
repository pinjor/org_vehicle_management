import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_state.dart';
import '../../state/shell_tab.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/fleet_motion.dart';
import '../driver/driver_dashboard_screen.dart';
import '../driver/my_trips_screen.dart';
import '../employee/book_ride_screen.dart';
import '../employee/employee_home_screen.dart';
import '../employee/my_rides_screen.dart';
import 'profile_screen.dart';

/// Web bottom nav:
/// Employee: Ride | Trips (Account via header / home icon — same as driver)
/// Driver: Home | Trips (Account via header icon)
class RoleShell extends StatefulWidget {
  const RoleShell({super.key});

  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> {
  late final PageController _pages;
  ShellTabController? _tabs;
  int _pageCount = 1;

  @override
  void initState() {
    super.initState();
    final initial = context.read<ShellTabController>().index;
    _pages = PageController(initialPage: initial);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabs = context.read<ShellTabController>();
    if (!identical(_tabs, tabs)) {
      _tabs?.removeListener(_onTabChanged);
      _tabs = tabs;
      _tabs!.addListener(_onTabChanged);
    }
  }

  @override
  void dispose() {
    _tabs?.removeListener(_onTabChanged);
    _pages.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted || !_pages.hasClients) return;
    final i = _tabs!.index.clamp(0, _pageCount - 1);
    final current = _pages.page?.round() ?? _pages.initialPage;
    if (current == i) return;
    _pages.animateToPage(
      i,
      duration: FleetMotion.tab,
      curve: FleetMotion.ease,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final tab = context.watch<ShellTabController>();
    final user = auth.user;
    final driver = auth.useDriverShell;
    final first = user?.fullName.split(' ').first ?? 'there';

    if (user?.isDispatcher == true) {
      return Scaffold(
        backgroundColor: FleetTheme.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Transport admin',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Admin tools (trips, fleet, drivers) run on the web console. Use the website on a computer or large screen.',
                  style: TextStyle(fontWeight: FontWeight.w600, color: FleetTheme.mutedFg, height: 1.4),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () => auth.logout(),
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final pages = driver
        ? const [DriverDashboardScreen(), MyTripsScreen()]
        : const [EmployeeHomeScreen(), MyRidesScreen()];
    _pageCount = pages.length;

    final safeIndex = tab.index.clamp(0, pages.length - 1);
    if (safeIndex != tab.index) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<ShellTabController>().go(safeIndex);
      });
    }

    final items = driver
        ? const [
            _NavSpec(Icons.home_outlined, Icons.home, 'Home'),
            _NavSpec(Icons.schedule_outlined, Icons.schedule, 'Trips'),
          ]
        : const [
            _NavSpec(Icons.directions_car_outlined, Icons.directions_car, 'Ride'),
            _NavSpec(Icons.schedule_outlined, Icons.schedule, 'Trips'),
          ];

    late final String title;
    late final String sub;
    if (driver) {
      title = safeIndex == 0 ? 'Hi, $first' : 'My trips';
      sub = safeIndex == 0 ? 'Your trips' : 'Open a trip to start';
    } else {
      title = safeIndex == 0 ? 'Hi, $first' : 'My trips';
      sub = safeIndex == 0 ? 'Book a vehicle' : 'Active and past trips';
    }

    void openProfile() {
      fleetPush(
        context,
        Scaffold(
          backgroundColor: FleetTheme.background,
          appBar: AppBar(title: const Text('Profile')),
          body: const ProfileScreen(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: FleetTheme.background,
      appBar: AppBar(
              key: ValueKey('appbar-$safeIndex'),
              title: AnimatedSwitcher(
                duration: FleetMotion.fast,
                transitionBuilder: fleetFadeSlideTransition,
                child: Column(
                  key: ValueKey('$title|$sub'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                    Text(sub, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: FleetTheme.mutedFg)),
                  ],
                ),
              ),
              toolbarHeight: 60,
              actions: [
                if (!driver && safeIndex == 1)
                  IconButton(
                    tooltip: 'Book ride',
                    onPressed: () => fleetPush(context, const BookRideScreen()),
                    icon: const Icon(Icons.add),
                  ),
                IconButton(
                  tooltip: 'Account',
                  onPressed: openProfile,
                  icon: const Icon(Icons.person_outline),
                ),
              ],
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: FleetTheme.border),
              ),
            ),
      body: PageView(
        controller: _pages,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (i) {
          if (context.read<ShellTabController>().index != i) {
            context.read<ShellTabController>().go(i);
          }
        },
        children: [
          for (var i = 0; i < pages.length; i++)
            _KeepAliveTab(key: ValueKey('tab-$i'), child: pages[i]),
        ],
      ),
      bottomNavigationBar: _RideBottomNav(
        index: safeIndex,
        items: items,
        onTap: (i) => context.read<ShellTabController>().go(i),
      ),
    );
  }
}

class _NavSpec {
  const _NavSpec(this.icon, this.activeIcon, this.label);
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class _KeepAliveTab extends StatefulWidget {
  const _KeepAliveTab({super.key, required this.child});
  final Widget child;

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _RideBottomNav extends StatelessWidget {
  const _RideBottomNav({required this.index, required this.items, required this.onTap});
  final int index;
  final List<_NavSpec> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: FleetTheme.surface.withValues(alpha: 0.97),
        border: const Border(top: BorderSide(color: FleetTheme.border)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5A4630).withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, -4),
            spreadRadius: -8,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final slot = constraints.maxWidth / items.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: FleetMotion.tab,
                    curve: FleetMotion.ease,
                    top: 0,
                    left: slot * index + slot * 0.28,
                    width: slot * 0.44,
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: FleetTheme.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: InkWell(
                            onTap: () => onTap(i),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedScale(
                                  scale: i == index ? 1.08 : 1,
                                  duration: FleetMotion.fast,
                                  curve: FleetMotion.ease,
                                  child: AnimatedSwitcher(
                                    duration: FleetMotion.fast,
                                    child: Icon(
                                      i == index ? items[i].activeIcon : items[i].icon,
                                      key: ValueKey('${items[i].label}-$i-$index'),
                                      size: 22,
                                      color: i == index ? FleetTheme.primary : FleetTheme.mutedFg,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                AnimatedDefaultTextStyle(
                                  duration: FleetMotion.fast,
                                  curve: FleetMotion.ease,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: i == index ? FontWeight.w800 : FontWeight.w600,
                                    color: i == index ? FleetTheme.primary : FleetTheme.mutedFg,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(items[i].label),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
