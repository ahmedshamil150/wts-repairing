import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout.dart';
import '../common/widgets.dart';
import '../data/data.dart';
import '../repairs/repair_detail_screen.dart';
import '../repairs/repair_widgets.dart';

/// Money tab: totals for estimates, agreed charges, money received and
/// what is still outstanding, plus every job's money line. Every member
/// can open a job and correct its money details.
class MoneyScreen extends ConsumerStatefulWidget {
  const MoneyScreen({super.key});

  @override
  ConsumerState<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends ConsumerState<MoneyScreen> {
  String _mode = 'All';

  bool _matches(Map<String, dynamic> job) {
    return switch (_mode) {
      'Outstanding' => repairOutstanding(job) > 0,
      'Paid' => repairPaymentState(job) == 'Paid',
      'No charge' => repairPaymentState(job) == 'No charge',
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final repairs = ref.watch(repairsProvider);
    final scheme = Theme.of(context).colorScheme;

    return repairs.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => EmptyState(
        icon: Icons.error_outline,
        message: errorMessage(error),
        onRetry: () => ref.invalidate(repairsProvider),
      ),
      data: (jobs) {
        if (jobs.isEmpty) {
          return const EmptyState(
            icon: Icons.payments_outlined,
            message: 'No repair jobs to show money for yet.',
          );
        }
        final summary = repairMoneySummary(jobs);
        final counts = <String, int>{
          'All': jobs.length,
          'Outstanding': jobs.where((j) => repairOutstanding(j) > 0).length,
          'Paid': jobs.where((j) => repairPaymentState(j) == 'Paid').length,
          'No charge': jobs
              .where((j) => repairPaymentState(j) == 'No charge')
              .length,
        };
        final filtered = jobs.where(_matches).toList();

        return AppRefresh(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = isPhoneLayout(context) ? 2 : 4;
                  final cards = [
                    RepairStatCard(
                      label: 'Estimated',
                      value: _money(summary.estimated),
                      icon: Icons.request_quote_outlined,
                      color: scheme.primary,
                    ),
                    RepairStatCard(
                      label: 'Final charges',
                      value: _money(summary.finalCost),
                      icon: Icons.receipt_long_outlined,
                      color: context.colors.info,
                    ),
                    RepairStatCard(
                      label: 'Money received',
                      value: _money(summary.received),
                      icon: Icons.payments_outlined,
                      color: context.colors.success,
                    ),
                    RepairStatCard(
                      label: 'Outstanding',
                      value: _money(summary.outstanding),
                      icon: Icons.account_balance_wallet_outlined,
                      color: scheme.error,
                    ),
                  ];
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cards.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisExtent: 72,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemBuilder: (context, index) => cards[index],
                  );
                },
              ),
              const SizedBox(height: 4),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    for (final mode in const [
                      'All',
                      'Outstanding',
                      'Paid',
                      'No charge',
                    ]) ...[
                      ChoiceChip(
                        label: Text('$mode (${counts[mode] ?? 0})'),
                        selected: _mode == mode,
                        onSelected: (_) => setState(() => _mode = mode),
                        selectedColor: scheme.primary,
                        labelStyle: TextStyle(
                          color: _mode == mode
                              ? Colors.white
                              : scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        backgroundColor: context.colors.isDark
                            ? context.colors.quietFill
                            : scheme.surface,
                        side: BorderSide(color: scheme.outlineVariant),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No repairs match this money filter.',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                )
              else
                for (final job in filtered)
                  _MoneyJobCard(
                    job: job,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            RepairDetailScreen(job: job, initialTab: 2),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }

  String _money(double value) {
    final text = repairAmountText(value);
    return text.isEmpty ? '0' : text;
  }
}

class _MoneyJobCard extends StatelessWidget {
  const _MoneyJobCard({required this.job, required this.onTap});

  final Map<String, dynamic> job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final customer =
        ((job['customers'] as Map?)?['name'] ?? '').toString().trim();
    final status = '${job['status'] ?? ''}';
    final paymentState = repairPaymentState(job);
    final paymentColor = switch (paymentState) {
      'Paid' => context.colors.success,
      'Part paid' => context.colors.warning,
      'Unpaid' => scheme.error,
      _ => scheme.outline,
    };
    final estimated = repairAmountText(job['estimated_cost']);
    final finalCost = repairAmountText(job['final_cost']);
    final received = repairAmountText(job['money_received']);
    final outstanding = repairAmountText(repairOutstanding(job));

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${job['job_number'] ?? ''}',
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        customer.isEmpty ? 'Customer not recorded' : customer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    RepairStatusChip(status: status, dense: true),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: paymentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        paymentState,
                        style: TextStyle(
                            color: paymentColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            RepairKeyValue(
                label: 'Estimated',
                value: estimated.isEmpty ? '' : estimated,
                empty: '-'),
            RepairKeyValue(
                label: 'Final cost',
                value: finalCost.isEmpty ? '' : finalCost,
                empty: '-'),
            RepairKeyValue(
                label: 'Money received',
                value: received.isEmpty ? '' : received,
                empty: '0'),
            RepairKeyValue(
                label: 'Outstanding',
                value: outstanding.isEmpty ? '' : outstanding,
                empty: '0'),
          ],
        ),
      ),
    );
  }
}
