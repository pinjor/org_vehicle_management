import 'package:flutter/material.dart';

/// Shared mobile layout helpers for phone screens.
class MobileLayout {
  static EdgeInsets pagePadding(BuildContext context, {double bottomExtra = 24}) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return EdgeInsets.fromLTRB(16, 12, 16, bottomExtra + bottom);
  }

  static double heroHeight(BuildContext context, {double preferred = 140}) {
    final h = MediaQuery.sizeOf(context).height;
    if (h < 700) return 100;
    if (h < 800) return 120;
    return preferred;
  }

  static double authIllusHeight(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    if (h < 700) return 96;
    if (h < 820) return 120;
    return 148;
  }
}

/// Clamps system font scale so layouts don't explode on Xiaomi large text.
class MobileTextScaler extends StatelessWidget {
  const MobileTextScaler({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final clamped = mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.15);
    return MediaQuery(
      data: mq.copyWith(textScaler: clamped),
      child: child,
    );
  }
}
