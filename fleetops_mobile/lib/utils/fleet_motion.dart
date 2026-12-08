import 'package:flutter/material.dart';

/// Shared motion tokens for Vehicle Management System mobile.
abstract final class FleetMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration page = Duration(milliseconds: 320);
  static const Duration tab = Duration(milliseconds: 280);
  static const Curve ease = Curves.easeOutCubic;
  static const Curve easeIn = Curves.easeInCubic;
}

/// Soft slide + fade used for pushed routes on every platform.
class FleetPageTransitionsBuilder extends PageTransitionsBuilder {
  const FleetPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _fleetPageTransition(animation, secondaryAnimation, child);
  }
}

Widget _fleetPageTransition(
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final curved = CurvedAnimation(parent: animation, curve: FleetMotion.ease, reverseCurve: FleetMotion.easeIn);
  final slide = Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero).animate(curved);
  final fade = Tween<double>(begin: 0, end: 1).animate(curved);
  final out = CurvedAnimation(parent: secondaryAnimation, curve: FleetMotion.easeIn);
  final outSlide = Tween<Offset>(begin: Offset.zero, end: const Offset(-0.04, 0)).animate(out);

  return SlideTransition(
    position: outSlide,
    child: FadeTransition(
      opacity: fade,
      child: SlideTransition(position: slide, child: child),
    ),
  );
}

/// Explicit route when a custom duration is needed.
class FleetPageRoute<T> extends PageRouteBuilder<T> {
  FleetPageRoute({
    required WidgetBuilder builder,
    super.fullscreenDialog,
    super.settings,
  }) : super(
          transitionDuration: FleetMotion.page,
          reverseTransitionDuration: FleetMotion.fast,
          pageBuilder: (context, animation, secondaryAnimation) => builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _fleetPageTransition(animation, secondaryAnimation, child);
          },
        );
}

Future<T?> fleetPush<T extends Object?>(BuildContext context, Widget page, {bool fullscreenDialog = false}) {
  return Navigator.of(context).push<T>(
    FleetPageRoute<T>(builder: (_) => page, fullscreenDialog: fullscreenDialog),
  );
}

/// Fade + slight rise — good for auth ↔ shell.
Widget fleetFadeSlideTransition(Widget child, Animation<double> animation) {
  final curved = CurvedAnimation(parent: animation, curve: FleetMotion.ease, reverseCurve: FleetMotion.easeIn);
  return FadeTransition(
    opacity: curved,
    child: SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(curved),
      child: child,
    ),
  );
}
