import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout.dart';
import '../common/flag_sheet.dart';
import '../common/widgets.dart';
import '../data/data.dart';
import 'repair_filters.dart';
import 'repair_form_screen.dart';
import 'repair_send_back.dart';
import 'repair_widgets.dart';

/// Full-page repair details with four tabs: Overview, Items, Money and
/// Flags. Every member can edit every field, send the job back, manage
/// flags and delete the job.
class RepairDetailScreen extends ConsumerWidget {
  const RepairDetailScreen({super.key, required this.job, this.initialTab = 0});

  final Map<String, dynamic> job;
  final int initialTab;

  Map<String, dynamic> _live(WidgetRef ref) {
    final rows = ref.watch(repairsProvider).maybeWhen(
          data: (value) => value,
          orElse: () => const <Map<String, dynamic>>[],
        );
    for (final row in rows) {
      if (row['id'] == job['id']) return row;
    }
    return job;
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, Map<String, dynamic> current) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${current['job_number']}?'),
        content: const Text(
            'This removes the repair job and its items. It cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await deleteRepair(current['id'] as int);
      ref.invalidate(repairsProvider);
      ref.invalidate(flagsProvider);
      if (!context.mounted) return;
      navigator.pop();
      messenger.showSnackBar(SnackBar(
          content: Text('${current['job_number']} deleted.')));
    } catch (error) {
      if (!context.mounted) return;
      showSnack(context, errorMessage(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = _live(ref);
    final status = '${current['status'] ?? ''}';
    final isOpen = repairIsOpen(status);
    final scheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 4,
      initialIndex: initialTab.clamp(0, 3),
      child: Scaffold(
        appBar: AppBar(
          title: Text('${current['job_number'] ?? 'Repair'}'),
          actions: [
            IconButton(
              tooltip: 'Edit job',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RepairFormScreen(job: current),
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'More actions',
              onSelected: (value) {
                if (value == 'delete') _delete(context, ref, current);
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 19, color: scheme.error),
                      const SizedBox(width: 8),
                      Text('Delete repair',
                          style: TextStyle(color: scheme.error)),
                    ],
                  ),
                ),
              ],
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Items'),
              Tab(text: 'Money'),
              Tab(text: 'Flags'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OverviewTab(job: current),
            _ItemsTab(job: current),
            _MoneyTab(job: current),
            _FlagsTab(job: current),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RepairFormScreen(job: current),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit job'),
                  ),
                ),
                if (isOpen) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: () => showAppSheet<void>(
                        context: context,
                        title: 'Repaired - send it back',
                        heightFraction: 0.9,
                        builder: (sheetContext) => Padding(
                          padding: EdgeInsets.only(
                            bottom:
                                MediaQuery.of(sheetContext).viewInsets.bottom,
                          ),
                          child: RepairSendBackForm(job: current),
                        ),
                      ),
                      icon: const Icon(Icons.done_all),
                      label: const Text('Send back'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _dateOnly(Object? raw) {
  final text = '${raw ?? ''}'.trim();
  if (text.isEmpty) return '';
  final t = text.indexOf('T');
  return t > 0 ? text.substring(0, t) : text;
}

String _enteredByName(Map<String, dynamic> job) {
  final actor = job['profiles'];
  if (actor is! Map) return '';
  return '${actor['display_name'] ?? actor['username'] ?? ''}'.trim();
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({required this.job});

  final Map<String, dynamic> job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = '${job['status'] ?? ''}';
    final customer =
        ((job['customers'] as Map?)?['name'] ?? '').toString().trim();
    final enteredBy = _enteredByName(job);
    final created = _dateOnly(job['created_at']);
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: repairStatusColor(context, status)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.build_outlined,
                    color: repairStatusColor(context, status)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current status',
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 3),
                    RepairStatusChip(status: status),
                  ],
                ),
              ),
              if (repairIsOpen(status))
                Text('With us',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: context.colors.warning))
              else
                Text(status == 'Returned' ? 'Handed back' : 'Closed',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
        const RepairSectionTitle('Customer & dates'),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              RepairKeyValue(
                  label: 'Sent by',
                  value: customer.isEmpty ? '' : customer,
                  empty: 'Not recorded'),
              RepairKeyValue(label: 'Contact', value: '${job['customer_contact'] ?? ''}'),
              RepairKeyValue(label: 'Received on', value: '${job['received_at'] ?? ''}'),
              RepairKeyValue(
                  label: 'Delivered by', value: '${job['delivered_by'] ?? ''}'),
              RepairKeyValue(
                  label: 'Entered by',
                  value: enteredBy.isEmpty ? '' : enteredBy,
                  empty: 'Unknown'),
              RepairKeyValue(
                  label: 'Recorded on', value: created.isEmpty ? '' : created),
              RepairKeyValue(
                  label: 'Job ID',
                  value: job['id'] == null ? '' : '#${job['id']}'),
            ],
          ),
        ),
        const RepairSectionTitle('Problem & condition'),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              RepairKeyValue(
                  label: 'Problem', value: '${job['problem_description'] ?? ''}'),
              RepairKeyValue(
                  label: 'Accessories',
                  value: '${job['accessories_received'] ?? ''}'),
              RepairKeyValue(
                  label: 'Condition on arrival',
                  value: '${job['condition_on_arrival'] ?? ''}'),
              RepairKeyValue(
                  label: 'Repair notes', value: '${job['repair_notes'] ?? ''}'),
            ],
          ),
        ),
        const RepairSectionTitle('Return details'),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              RepairKeyValue(
                  label: 'Sent back on', value: '${job['returned_at'] ?? ''}'),
              RepairKeyValue(
                  label: 'Collected by', value: '${job['collected_by'] ?? ''}'),
              RepairKeyValue(
                  label: 'Return notes', value: '${job['return_notes'] ?? ''}'),
            ],
          ),
        ),
      ],
    );
  }
}

class _ItemsTab extends StatelessWidget {
  const _ItemsTab({required this.job});

  final Map<String, dynamic> job;

  @override
  Widget build(BuildContext context) {
    final items = repairJobItems(job);
    final totalQuantity = items.fold<int>(
      0,
      (sum, item) => sum + (item['quantity'] as num? ?? 1).toInt(),
    );
    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.inventory_2_outlined,
        message: 'No items recorded on this repair.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(
            '${items.length} line${items.length == 1 ? '' : 's'} / '
            '$totalQuantity item${totalQuantity == 1 ? '' : 's'}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        for (final item in items) _itemCard(context, item),
      ],
    );
  }

  Widget _itemCard(BuildContext context, Map<String, dynamic> item) {
    final scheme = Theme.of(context).colorScheme;
    final serial = '${item['serial_number'] ?? ''}'.trim();
    final notes = '${item['notes'] ?? ''}'.trim();
    final quantity = (item['quantity'] as num? ?? 1).toInt();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.colors.primaryTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    itemKindLabel('${item['equipment_type'] ?? 'machine'}'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: context.colors.brandText,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('${item['name_model'] ?? ''}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                ),
                Text('Qty $quantity',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 8),
            RepairKeyValue(
                label: 'Serial number',
                value: serial.isEmpty ? '' : serial,
                empty: 'Not recorded'),
            if (notes.isNotEmpty)
              RepairKeyValue(label: 'Item notes', value: notes),
          ],
        ),
      ),
    );
  }
}

class _MoneyTab extends StatelessWidget {
  const _MoneyTab({required this.job});

  final Map<String, dynamic> job;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final estimated = repairAmountText(job['estimated_cost']);
    final finalCost = repairAmountText(job['final_cost']);
    final received = repairAmountText(job['money_received']);
    final receivedBy = '${job['money_received_by'] ?? ''}'.trim();
    final charged = repairChargedAmount(job);
    final outstanding = repairOutstanding(job);
    final paymentState = repairPaymentState(job);
    final paymentColor = switch (paymentState) {
      'Paid' => context.colors.success,
      'Part paid' => context.colors.warning,
      'Unpaid' => scheme.error,
      _ => scheme.outline,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Payment summary',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurfaceVariant)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: paymentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(paymentState,
                        style: TextStyle(
                            color: paymentColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              RepairKeyValue(
                  label: 'Estimated cost',
                  value: estimated.isEmpty ? '' : estimated,
                  empty: 'Not set'),
              RepairKeyValue(
                  label: 'Final cost',
                  value: finalCost.isEmpty ? '' : finalCost,
                  empty: 'Not set'),
              RepairKeyValue(
                  label: 'Charged',
                  value: repairAmountText(charged),
                  empty: '0'),
              RepairKeyValue(
                  label: 'Money received',
                  value: received.isEmpty ? '' : received,
                  empty: '0'),
              RepairKeyValue(
                  label: 'Received by',
                  value: receivedBy.isEmpty ? '' : receivedBy,
                  empty: 'Not recorded'),
              const Divider(height: 20),
              RepairKeyValue(
                  label: 'Outstanding',
                  value: repairAmountText(outstanding),
                  empty: '0'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Money can be corrected from Edit job at any time, by any team member.',
          style: TextStyle(fontSize: 12, color: scheme.outline),
        ),
      ],
    );
  }
}

class _FlagsTab extends ConsumerWidget {
  const _FlagsTab({required this.job});

  final Map<String, dynamic> job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flags = ref.watch(flagsProvider).maybeWhen(
          data: (value) => value,
          orElse: () => const <Map<String, dynamic>>[],
        );
    final onJob =
        flagIndex(flags)[flagRepairKey(job['id'] as int)] ?? const [];
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        if (onJob.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Icon(Icons.flag_outlined, size: 44, color: scheme.outline),
                const SizedBox(height: 10),
                Text('No flags on this repair yet.',
                    style: TextStyle(color: scheme.onSurfaceVariant)),
              ],
            ),
          )
        else
          for (final flag in onJob)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: colorFromHex('${flag['color']}'),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            flagNoteText(flag),
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                          if (_dateOnly(flag['created_at']).isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                'Added ${_dateOnly(flag['created_at'])}',
                                style: TextStyle(
                                    fontSize: 11.5, color: scheme.outline),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
          onPressed: () => showFlagSheet(
            context,
            ref,
            target: {'repair_id': job['id']},
          ),
          icon: Icon(Icons.flag_outlined,
              size: 18,
              color: onJob.isEmpty
                  ? null
                  : colorFromHex('${onJob.first['color']}')),
          label: Text(onJob.isEmpty
              ? 'Flag this repair'
              : 'Manage flags (${onJob.length})'),
        ),
        const SizedBox(height: 8),
        Text(
          'Every team member can add or remove flags and notes on a repair.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: scheme.outline),
        ),
      ],
    );
  }
}
