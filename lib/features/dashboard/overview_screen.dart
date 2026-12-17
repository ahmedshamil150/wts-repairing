import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout.dart';
import '../auth/auth_controller.dart';
import '../common/widgets.dart';
import '../data/data.dart';
import '../repairs/repair_detail_screen.dart';
import '../repairs/repair_form_screen.dart';
import '../repairs/repair_widgets.dart';
import '../shell/repair_navigation.dart';

/// Overview tab: live counts for every repair status, money totals, and
/// the newest jobs with quick links into the other tabs.
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repairs = ref.watch(repairsProvider);
    final flags = ref.watch(flagsProvider).maybeWhen(
          data: (rows) => rows,
          orElse: () => const <Map<String, dynamic>>[],
        );
    final profile = ref.watch(profileProvider).maybeWhen(
          data: (row) => row,
          orElse: () => null,
        );
    final name =
        '${profile?['display_name'] ?? profile?['username'] ?? ''}'.trim();

    return repairs.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => EmptyState(
        icon: Icons.error_outline,
        message: errorMessage(error),
        onRetry: () => ref.invalidate(repairsProvider),
      ),
      data: (jobs) {
        final counts = repairStatusCounts(jobs);
        final money = repairMoneySummary(jobs);
        final open = jobs.where((job) => repairIsOpen('${job['status']}')).length;
        final flaggedIds = {
          for (final flag in flags)
            if (flag['repair_id'] is int) flag['repair_id'] as int,
        };
        final scheme = Theme.of(context).colorScheme;

        return AppRefresh(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            children: [
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Repair overview' : 'Hello, $name',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${jobs.length} repair job${jobs.length == 1 ? '' : 's'} '
                      'in total / $open still with us / ${flaggedIds.length} flagged',
                      style: TextStyle(
                          fontSize: 12.5, color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const RepairFormScreen(),
                              ),
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('New repair'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => ref
                                .read(repairShellTabProvider.notifier)
                                .set(1),
                            icon: const Icon(Icons.list_alt_outlined, size: 18),
                            label: const Text('All repairs'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const RepairSectionTitle('At a glance'),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = isPhoneLayout(context) ? 2 : 3;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 6,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisExtent: 72,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemBuilder: (context, index) {
                      final cards = [
                        RepairStatCard(
                          label: 'Total repairs',
                          value: '${jobs.length}',
                          icon: Icons.build_outlined,
                          color: scheme.primary,
                        ),
                        RepairStatCard(
                          label: 'Open with us',
                          value: '$open',
                          icon: Icons.pending_actions_outlined,
                          color: context.colors.warning,
                        ),
                        RepairStatCard(
                          label: 'Returned',
                          value: '${counts['Returned'] ?? 0}',
                          icon: Icons.assignment_turned_in_outlined,
                          color: context.colors.success,
                        ),
                        RepairStatCard(
                          label: 'Cancelled',
                          value: '${counts['Cancelled'] ?? 0}',
                          icon: Icons.cancel_outlined,
                          color: scheme.outline,
                        ),
                        RepairStatCard(
                          label: 'Money received',
                          value: repairAmountText(money.received).isEmpty
                              ? '0'
                              : repairAmountText(money.received),
                          icon: Icons.payments_outlined,
                          color: context.colors.success,
                        ),
                        RepairStatCard(
                          label: 'Outstanding',
                          value: repairAmountText(money.outstanding).isEmpty
                              ? '0'
                              : repairAmountText(money.outstanding),
                          icon: Icons.account_balance_wallet_outlined,
                          color: scheme.error,
                        ),
                      ];
                      return cards[index];
                    },
                  );
                },
              ),
              const RepairSectionTitle('Jobs by status'),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(
                  children: [
                    for (var i = 0; i < kRepairStatuses.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      InkWell(
                        onTap: () =>
                            ref.read(repairShellTabProvider.notifier).set(1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: repairStatusColor(
                                      context, kRepairStatuses[i]),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(kRepairStatuses[i],
                                    style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600)),
                              ),
                              Text('${counts[kRepairStatuses[i]] ?? 0}',
                                  style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (flaggedIds.isNotEmpty) ...[
                const RepairSectionTitle('Flagged'),
                AppCard(
                  onTap: () =>
                      ref.read(repairShellTabProvider.notifier).set(3),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(Icons.flag_outlined,
                          size: 20, color: scheme.error),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${flaggedIds.length} flagged repair'
                          '${flaggedIds.length == 1 ? '' : 's'} need attention',
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Icon(Icons.chevron_right, color: scheme.outline),
                    ],
                  ),
                ),
              ],
              RepairSectionTitle(
                'Recent repairs',
                top: 16,
              ),
              if (jobs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No repairs recorded yet. Tap New repair to add the first one.',
                    style: TextStyle(fontSize: 13, color: scheme.outline),
                  ),
                )
              else ...[
                for (final job in jobs.take(5))
                  RepairJobCard(
                    job: job,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RepairDetailScreen(job: job),
                      ),
                    ),
                  ),
                if (jobs.length > 5)
                  Center(
                    child: TextButton(
                      onPressed: () => ref
                          .read(repairShellTabProvider.notifier)
                          .set(1),
                      child: Text('See all ${jobs.length} repairs'),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
