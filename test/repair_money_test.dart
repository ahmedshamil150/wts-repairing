import 'package:flutter_test/flutter_test.dart';

import 'package:repair_management/features/data/data.dart';

void main() {
  test('repairMoneyText joins the amount and the person', () {
    expect(
      repairMoneyText({'money_received': 5000, 'money_received_by': 'Ahmed'}),
      '5000 — received by Ahmed',
    );
  });

  test('repairMoneyText shows the amount alone without a person', () {
    expect(repairMoneyText({'money_received': 2500.5}), '2500.5');
    expect(
      repairMoneyText({'money_received': 2500.5, 'money_received_by': '   '}),
      '2500.5',
    );
  });

  test('repairMoneyText is empty for zero or missing amounts', () {
    expect(repairMoneyText(<String, dynamic>{}), '');
    expect(repairMoneyText({'money_received': null}), '');
    expect(
      repairMoneyText({'money_received': 0, 'money_received_by': 'Usman'}),
      '',
    );
    expect(repairMoneyText({'money_received': 'abc'}), '');
  });

  test('repairMoneyText keeps decimal amounts', () {
    expect(
      repairMoneyText({'money_received': 1234.25, 'money_received_by': 'Irshad'}),
      '1234.25 — received by Irshad',
    );
  });

  test('all six repair statuses are open or closed as expected', () {
    expect(
      kRepairStatuses,
      [
        'Received',
        'In Progress',
        'Awaiting Parts',
        'Ready',
        'Returned',
        'Cancelled',
      ],
    );
    for (final status in kRepairStatuses) {
      expect(repairIsOpen(status), status != 'Returned' && status != 'Cancelled');
    }
  });

  test('repairStatusCounts includes zeroes for every status', () {
    final counts = repairStatusCounts([
      {'status': 'Received'},
      {'status': 'Received'},
      {'status': 'In Progress'},
      {'status': 'Ready'},
      {'status': 'Returned'},
    ]);
    expect(counts, {
      'Received': 2,
      'In Progress': 1,
      'Awaiting Parts': 0,
      'Ready': 1,
      'Returned': 1,
      'Cancelled': 0,
    });
  });

  test('charged amount prefers final cost over the estimate', () {
    expect(repairChargedAmount({'estimated_cost': 5000}), 5000);
    expect(repairChargedAmount({'estimated_cost': 5000, 'final_cost': 6500}), 6500);
    expect(repairChargedAmount({'final_cost': 0}), 0);
    expect(
      repairChargedAmount({'estimated_cost': '5000.5', 'final_cost': null}),
      5000.5,
    );
  });

  test('outstanding and payment state cover every payment case', () {
    expect(repairOutstanding({'estimated_cost': 5000, 'money_received': 2000}), 3000);
    expect(repairOutstanding({'estimated_cost': 5000, 'money_received': 7000}), 0);
    expect(repairPaymentState({}), 'No charge');
    expect(repairPaymentState({'final_cost': 5000}), 'Unpaid');
    expect(repairPaymentState({'final_cost': 5000, 'money_received': 2000}), 'Part paid');
    expect(repairPaymentState({'final_cost': 5000, 'money_received': 5000}), 'Paid');
    expect(
      repairPaymentState({'final_cost': 5000, 'money_received': 4999.996}),
      'Paid',
    );
  });

  test('repairMoneySummary totals all jobs', () {
    final summary = repairMoneySummary([
      {'estimated_cost': 5000, 'final_cost': 6500, 'money_received': 2000},
      {'estimated_cost': 1000, 'money_received': 1500},
    ]);
    expect(summary.estimated, 6000);
    expect(summary.finalCost, 6500);
    expect(summary.received, 3500);
    expect(summary.outstanding, 4500);
  });

  test('repairAmountText trims whole numbers and leaves blanks empty', () {
    expect(repairAmountText(5000), '5000');
    expect(repairAmountText(5000.0), '5000');
    expect(repairAmountText(5000.5), '5000.5');
    expect(repairAmountText(null), '');
    expect(repairAmountText(''), '');
  });
}
