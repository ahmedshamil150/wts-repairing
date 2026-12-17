import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common/flag_sheet.dart';
import '../common/widgets.dart';
import '../data/data.dart';
import 'repair_filters.dart';

/// The colour a repair status uses on chips, dots and icons.
Color repairStatusColor(BuildContext context, String status) {
  final scheme = Theme.of(context).colorScheme;
  final colors = context.colors;
  return switch (status) {
    'Received' => colors.info,
    'In Progress' => colors.warning,
    'Awaiting Parts' =>
      colors.isDark ? const Color(0xFFD39BE0) : const Color(0xFF7B1FA2),
    'Ready' => colors.success,
    'Returned' => colors.isDark ? const Color(0xFF86C6EE) : kBrandBlue,
    'Cancelled' => scheme.outline,
    _ => scheme.outline,
  };
}

class RepairStatusChip extends StatelessWidget {
  const RepairStatusChip({super.key, required this.status, this.dense = false});

  final String status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final color = repairStatusColor(context, status);
    final label = status.trim().isEmpty ? 'Unknown' : status;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 7 : 8,
        vertical: dense ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: dense ? 10.5 : 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class RepairInfoTag extends StatelessWidget {
  const RepairInfoTag({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: context.colors.quietFill,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: scheme.outline),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RepairSectionTitle extends StatelessWidget {
  const RepairSectionTitle(this.text, {super.key, this.top = 16});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: 6, left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// One repair job card: who sent it, when it came in / went back, its
/// status, items, cost / money and model line. Used on every list tab.
class RepairJobCard extends ConsumerWidget {
  const RepairJobCard({super.key, required this.job, required this.onTap});

  final Map<String, dynamic> job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final status = '${job['status'] ?? ''}';
    final statusColor = repairStatusColor(context, status);
    final customer =
        ((job['customers'] as Map?)?['name'] ?? '').toString().trim();
    final items = repairJobItems(job);
    final cost = repairAmountText(job['final_cost']);
    final estimate = repairAmountText(job['estimated_cost']);
    final received = repairAmountText(job['money_received']);
    final returned = '${job['returned_at'] ?? ''}'.trim();
    final models = [
      for (final item in items)
        if ('${item['name_model'] ?? ''}'.trim().isNotEmpty)
          '${item['name_model']}'.trim(),
    ].join(' / ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: statusColor.withValues(alpha: 0.12),
                    child: Icon(Icons.build_outlined,
                        size: 19, color: statusColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            FlagDot(targetKey: flagRepairKey(job['id'] as int)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${job['job_number'] ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15),
                              ),
                            ),
                          ],
                        ),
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
                  RepairStatusChip(status: status),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  RepairInfoTag(
                    icon: Icons.event_available_outlined,
                    text: 'In ${job['received_at'] ?? '-'}',
                  ),
                  if (returned.isNotEmpty)
                    RepairInfoTag(
                      icon: Icons.assignment_turned_in_outlined,
                      text: 'Back $returned',
                    ),
                  RepairInfoTag(
                    icon: Icons.inventory_2_outlined,
                    text: '${items.length} item${items.length == 1 ? '' : 's'}',
                  ),
                  if (cost.isNotEmpty)
                    RepairInfoTag(
                        icon: Icons.request_quote_outlined,
                        text: 'Cost $cost')
                  else if (estimate.isNotEmpty)
                    RepairInfoTag(
                        icon: Icons.request_quote_outlined,
                        text: 'Est. $estimate'),
                  if (received.isNotEmpty)
                    RepairInfoTag(
                        icon: Icons.payments_outlined,
                        text: 'Received $received'),
                ],
              ),
              if (models.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  models,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: scheme.onSurface),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The plain "label - value" card row used across detail tabs.
class RepairKeyValue extends StatelessWidget {
  const RepairKeyValue({
    super.key,
    required this.label,
    required this.value,
    this.empty = '-',
  });

  final String label;
  final String value;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shown = value.trim().isEmpty ? empty : value.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 124,
            child: Text(label,
                style: TextStyle(color: scheme.outline, fontSize: 13)),
          ),
          Expanded(
            child: SelectableText(
              shown,
              style: TextStyle(
                fontSize: 13.5,
                color: shown == empty ? scheme.outline : scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small metric card used on the Overview and Money tabs.
class RepairStatCard extends StatelessWidget {
  const RepairStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tone = color ?? scheme.primary;
    return AppCard(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: tone),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11.5, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
