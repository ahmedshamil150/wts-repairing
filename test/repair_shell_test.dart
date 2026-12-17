import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:repair_management/core/theme.dart';
import 'package:repair_management/features/auth/auth_controller.dart';
import 'package:repair_management/features/data/data.dart';
import 'package:repair_management/features/shell/repair_shell.dart';

final _jobs = [
  {
    'id': 1,
    'job_number': 'JOB-1',
    'status': 'Received',
    'received_at': '10-01-2026',
    'problem_description': 'No image',
    'customers': {'name': 'Ali Traders'},
    'estimated_cost': 5000,
    'repair_items': [
      {
        'id': 10,
        'equipment_type': 'machine',
        'name_model': 'Mindray DC-40',
        'serial_number': 'SN-1',
        'quantity': 1,
      },
    ],
  },
];

Widget _app() {
  return ProviderScope(
    overrides: [
      repairsProvider.overrideWith((ref) async => _jobs),
      flagsProvider.overrideWith((ref) async => const <Map<String, dynamic>>[]),
      flagDefsProvider
          .overrideWith((ref) async => const <Map<String, dynamic>>[]),
      profileProvider.overrideWith((ref) async => const <String, dynamic>{
            'id': 'viewer-1',
            'username': 'viewer1',
            'display_name': 'Viewer One',
            'role': 'viewer',
            'created_at': '2026-01-01T10:00:00',
          }),
      customersProvider
          .overrideWith((ref) async => const <Map<String, dynamic>>[]),
      productsProvider
          .overrideWith((ref) async => const <Map<String, dynamic>>[]),
      allItemsProvider.overrideWith((ref) async => const <InventoryItem>[]),
      missingItemKeysProvider
          .overrideWith((ref) async => const <String>{}),
    ],
    child: MaterialApp(
      theme: buildAppTheme(Brightness.light),
      home: const RepairShell(),
    ),
  );
}

Future<void> _pumpFrames(WidgetTester tester, [int frames = 20]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('shell exposes separate repair app tabs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await _pumpFrames(tester);

    expect(find.text('Overview'), findsWidgets);
    expect(find.text('Repairs'), findsOneWidget);
    expect(find.text('Money'), findsOneWidget);
    expect(find.text('Flags'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    expect(find.text('At a glance'), findsOneWidget);

    await tester.tap(find.text('Money'));
    await _pumpFrames(tester);
    expect(find.text('Estimated'), findsWidgets);
    expect(find.text('Outstanding'), findsWidgets);

    await tester.tap(find.text('Flags'));
    await _pumpFrames(tester);
    expect(find.text('Flagged repairs (0)'), findsOneWidget);

    await tester.tap(find.text('More'));
    await _pumpFrames(tester);
    expect(find.text('Dark mode'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    await tester.tap(find.text('Repairs'));
    await _pumpFrames(tester);
    expect(find.text('JOB-1'), findsOneWidget);
  });
}
