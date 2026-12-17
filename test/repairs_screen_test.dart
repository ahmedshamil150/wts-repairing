import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:repair_management/core/theme.dart';
import 'package:repair_management/features/auth/auth_controller.dart';
import 'package:repair_management/features/data/data.dart';
import 'package:repair_management/features/repairs/repairs_screen.dart';

Map<String, dynamic> _job(
  int id, {
  required String jobNumber,
  required String customer,
  String status = 'Received',
  String receivedAt = '10-01-2026',
  String? returnedAt,
  String model = 'Mindray DC-40',
  num? estimatedCost,
  num? finalCost,
  num? moneyReceived,
  String? moneyReceivedBy,
}) =>
    {
      'id': id,
      'job_number': jobNumber,
      'status': status,
      'received_at': receivedAt,
      'returned_at': returnedAt,
      'customer_contact': '0300-1234567',
      'delivered_by': 'Ali',
      'accessories_received': 'Probe + power cable',
      'condition_on_arrival': 'Powers on',
      'problem_description': 'No image',
      'repair_notes': 'Replaced board',
      'return_notes': 'Tested at pickup',
      'collected_by': 'Customer',
      'customers': {'name': customer},
      'estimated_cost': estimatedCost,
      'final_cost': finalCost,
      'money_received': moneyReceived,
      'money_received_by': moneyReceivedBy,
      'repair_items': [
        {
          'id': id * 10,
          'equipment_type': 'machine',
          'name_model': model,
          'serial_number': 'SN-$id',
          'quantity': 1,
          'notes': 'Main unit',
        },
      ],
    };

final _jobs = [
  _job(1, jobNumber: 'JOB-1', customer: 'Ali Traders', estimatedCost: 5000),
  _job(
    2,
    jobNumber: 'JOB-2',
    customer: 'Bilal Diagnostics',
    status: 'In Progress',
    model: 'SonoSite M-Turbo with a very long model name for wrapping',
  ),
  _job(
    3,
    jobNumber: 'JOB-3',
    customer: 'Chand Clinic',
    status: 'Returned',
    returnedAt: '20-01-2026',
    finalCost: 20000,
    moneyReceived: 15000,
    moneyReceivedBy: 'Ahmed',
  ),
];

const _viewerProfile = <String, dynamic>{
  'id': 'viewer-1',
  'username': 'viewer1',
  'display_name': 'Viewer One',
  'role': 'viewer',
  'created_at': '2026-01-01T10:00:00',
};

Widget _app({Widget? home}) {
  return ProviderScope(
    overrides: [
      repairsProvider.overrideWith((ref) async => _jobs),
      flagsProvider.overrideWith((ref) async => const <Map<String, dynamic>>[]),
      flagDefsProvider
          .overrideWith((ref) async => const <Map<String, dynamic>>[]),
      profileProvider.overrideWith((ref) async => _viewerProfile),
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
      home: Scaffold(body: home ?? const RepairsScreen()),
    ),
  );
}

Future<void> _pumpFrames(WidgetTester tester, [int frames = 20]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  Future<void> pumpScreen(WidgetTester tester,
      {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app());
    await _pumpFrames(tester);
  }

  testWidgets('lists every job without squeezing the row', (tester) async {
    await pumpScreen(tester);
    expect(find.text('JOB-1'), findsOneWidget);
    expect(find.text('JOB-2'), findsOneWidget);
    expect(find.text('JOB-3'), findsOneWidget);
    expect(find.text('Ali Traders'), findsOneWidget);
    expect(find.text('3 repairs'), findsOneWidget);
  });

  testWidgets('quick chips narrow the list to one state', (tester) async {
    await pumpScreen(tester);
    final chip = find.text('Sent back (1)');
    await tester.ensureVisible(chip);
    await _pumpFrames(tester);
    await tester.tap(chip);
    await _pumpFrames(tester);

    expect(find.text('JOB-3'), findsOneWidget);
    expect(find.text('JOB-1'), findsNothing);
    expect(find.text('JOB-2'), findsNothing);
    expect(find.text('1 repair'), findsOneWidget);
  });

  testWidgets('search finds a job by customer', (tester) async {
    await pumpScreen(tester);
    await tester.enterText(find.byType(TextField).first, 'bilal');
    await _pumpFrames(tester);

    expect(find.text('JOB-2'), findsOneWidget);
    expect(find.text('JOB-1'), findsNothing);
  });

  testWidgets('filter sheet opens and Apply stays on screen', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.byTooltip('Filters'));
    await _pumpFrames(tester);

    expect(find.text('Filter repairs'), findsWidgets);
    final apply = find.text('Apply filters');
    expect(apply, findsOneWidget);

    final rect = tester.getRect(apply);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(844));

    await tester.tap(apply);
    await _pumpFrames(tester);
    expect(find.text('Apply filters'), findsNothing);
  });

  testWidgets('new repair form has separate tabs for every section',
      (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.byTooltip('New repair'));
    await _pumpFrames(tester);

    expect(find.text('New repair'), findsWidgets);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Problem'), findsOneWidget);
    expect(find.text('Items'), findsOneWidget);
    expect(find.text('Money'), findsOneWidget);
    expect(find.text('Return'), findsOneWidget);
    expect(find.text('Who sent it'), findsWidgets);
    expect(find.text('Save repair'), findsOneWidget);

    await tester.tap(find.text('Items'));
    await _pumpFrames(tester);
    expect(find.text('From our stock'), findsOneWidget);
    expect(find.text('Outside item'), findsOneWidget);

    await tester.tap(find.text('Money'));
    await _pumpFrames(tester);
    expect(find.text('Estimated cost (optional)'), findsOneWidget);
    expect(find.text('Final cost (optional)'), findsOneWidget);
    expect(find.text('Money received (optional)'), findsOneWidget);

    await tester.tap(find.text('Return'));
    await _pumpFrames(tester);
    expect(find.text('Return details'), findsOneWidget);
    expect(find.text('Collected by (optional)'), findsOneWidget);
    expect(find.text('Return notes (optional)'), findsOneWidget);

    await tester.pageBack();
    await _pumpFrames(tester);
    expect(find.text('Save repair'), findsNothing);
  });

  testWidgets('the card carries the money of the repair', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Cost 20000'), findsOneWidget);
    expect(find.text('Received 15000'), findsOneWidget);
    expect(find.text('Est. 5000'), findsOneWidget);
  });

  testWidgets('detail screen has tabs for overview, items, money and flags',
      (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.text('JOB-3'));
    await _pumpFrames(tester);

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Items'), findsOneWidget);
    expect(find.text('Money'), findsOneWidget);
    expect(find.text('Flags'), findsOneWidget);
    expect(find.text('Customer & dates'), findsOneWidget);
    expect(find.text('Handed back'), findsOneWidget);
    expect(find.text('Ali Traders'), findsNothing);

    await tester.tap(find.text('Money'));
    await _pumpFrames(tester);
    expect(find.text('Payment summary'), findsOneWidget);
    expect(find.text('15000'), findsOneWidget);
    expect(find.text('Ahmed'), findsOneWidget);
    expect(find.text('Outstanding'), findsOneWidget);
  });

  testWidgets('a viewer can edit, send back and flag a repair', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.text('JOB-1'));
    await _pumpFrames(tester);

    expect(find.text('Edit job'), findsOneWidget);
    expect(find.text('Send back'), findsOneWidget);

    await tester.tap(find.text('Flags'));
    await _pumpFrames(tester);
    expect(find.text('Flag this repair'), findsOneWidget);
    await tester.tap(find.text('Flag this repair'));
    await _pumpFrames(tester);
    expect(find.text('Flag this case'), findsOneWidget);
    expect(find.text('Add flag'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _pumpFrames(tester);

    await tester.tap(find.text('Overview'));
    await _pumpFrames(tester);
    await tester.tap(find.text('Edit job'));
    await _pumpFrames(tester);

    expect(find.text('Edit JOB-1'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Problem'), findsOneWidget);
    expect(find.text('Items'), findsOneWidget);
    expect(find.text('Money'), findsOneWidget);
    expect(find.text('Return'), findsOneWidget);

    await tester.tap(find.text('Problem'));
    await _pumpFrames(tester);
    expect(find.text('Status'), findsWidgets);
    expect(find.text('Problem (optional)'), findsOneWidget);
    expect(find.text('Accessories received (optional)'), findsOneWidget);
    expect(find.text('Condition on arrival (optional)'), findsOneWidget);
    expect(find.text('What was checked / repaired (optional)'), findsOneWidget);

    await tester.tap(find.text('Items'));
    await _pumpFrames(tester);
    expect(find.text('Item type'), findsOneWidget);
    expect(find.text('Model *'), findsOneWidget);
    expect(find.text('Serial number (optional)'), findsOneWidget);
    expect(find.text('Quantity'), findsOneWidget);
    expect(find.text('Item notes (optional)'), findsOneWidget);
  });
}
