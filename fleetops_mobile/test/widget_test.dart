import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fleetops_mobile/main.dart';

void main() {
  testWidgets('App boots', (tester) async {
    await tester.pumpWidget(const VehicleManagementApp());
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
