import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api/api_client.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/shared/role_shell.dart';
import 'state/auth_state.dart';
import 'state/fleet_state.dart';
import 'state/shell_tab.dart';
import 'theme/fleet_theme.dart';
import 'utils/fleet_motion.dart';
import 'utils/mobile.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VehicleManagementApp());
}

class VehicleManagementApp extends StatelessWidget {
  const VehicleManagementApp({super.key});

  @override
  Widget build(BuildContext context) {
    final api = ApiClient();
    return MultiProvider(
      providers: [
        Provider.value(value: api),
        Provider(create: (_) => FleetRepository(api)),
        ChangeNotifierProvider(create: (_) => AuthState(api)..bootstrap()),
        ChangeNotifierProvider(create: (_) => ShellTabController()),
        ChangeNotifierProvider(create: (ctx) => RequestsController(ctx.read<FleetRepository>())),
        ChangeNotifierProvider(create: (ctx) => DriverTripsController(ctx.read<FleetRepository>())),
      ],
      child: MaterialApp(
        title: 'Vehicle Management System',
        debugShowCheckedModeBanner: false,
        theme: FleetTheme.light(),
        builder: (context, child) => MobileTextScaler(child: child ?? const SizedBox.shrink()),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final Widget child;
    final String key;
    if (auth.loading) {
      key = 'loading';
      child = const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else if (!auth.isLoggedIn) {
      key = 'auth';
      child = const AuthScreen();
    } else {
      key = 'shell';
      child = const RoleShell();
    }

    return AnimatedSwitcher(
      duration: FleetMotion.page,
      switchInCurve: FleetMotion.ease,
      switchOutCurve: FleetMotion.easeIn,
      transitionBuilder: fleetFadeSlideTransition,
      child: KeyedSubtree(key: ValueKey(key), child: child),
    );
  }
}
