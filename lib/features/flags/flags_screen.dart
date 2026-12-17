import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common/flag_sheet.dart';
import '../common/widgets.dart';
import '../data/data.dart';
import '../repairs/repair_detail_screen.dart';
import '../repairs/repair_filters.dart';
import '../repairs/repair_widgets.dart';

/// Flags tab: every flagged repair with its colour-coded notes, plus the
/// saved flag library. Tap a repair to add, change or remove its flags -
/// every team member can manage flags on repairs.
class FlagsScreen extends ConsumerStatefulWidget {
  const FlagsScreen({super.key});

  @override
  ConsumerState<FlagsScreen> createState() => _FlagsScreenState();
}

class _FlagsScreenState extends ConsumerState<FlagsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final repairs = ref.watch(repairsProvider);
    final flags = ref.watch(flagsProvider).maybeWhen(
          data: (rows) => rows,
          orElse: () => const <Map<String, dynamic>>[],
        );
    final defs = ref.watch(flagDefsProvider).maybeWhen(
          data: (rows) => rows,
          orElse: () => const <Map<String, dynamic>>[],
        );
    final scheme = Theme.of(context).colorScheme;

    final flagsByJob = <int, List<Map<String, dynamic>>>{};
    for (final flag in flags) {
      final id = flag['repair_id'];
      if (id is int) (flagsByJob[id] ??= []).add(flag);
    }

    return repairs.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => EmptyState(
        icon: Icons.error_outline,
        message: errorMessage(error),
        onRetry: () => ref.invalidate(repairsProvider),
      ),
      data: (jobs) {
        final flagged = jobs
            .where((job) => (flagsByJob[job['id'] as int] ?? const []).isNotEmpty)
            .toList();
        final query = _query.trim().toLowerCase();
        final shown = flagged.where((job) {
          if (query.isEmpty) return true;
          final flagText = (flagsByJob[job['id'] as int] ?? const [])
              .map((flag) => '${flag['note'] ?? ''}')
              .join(' ');
          return '${repairJobSearchText(job)} $flagText'.contains(query);
        }).toList();
        final flagCount = flagged.fold<int>(
            0, (sum, job) => sum + (flagsByJob[job['id'] as int]?.length ?? 0));

        return AppRefresh(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              SearchField(
                hint: 'Search flagged repairs or flag notes',
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
              ),
              if (defs.isNotEmpty) ...[
                const RepairSectionTitle('Saved flag library'),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final def in defs)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: context.colors.quietFill,
                                borderRadius: BorderRadius.circular(20),
                                border:
                                    Border.all(color: scheme.outlineVariant),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: colorFromHex('${def['color']}'),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${def['name']}',
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Apply these in one tap from a repair Flags tab.',
                        style: TextStyle(fontSize: 12, color: scheme.outline),
                      ),
                    ],
                  ),
                ),
              ],
              RepairSectionTitle(
                'Flagged repairs (${flagged.length})',
                top: 16,
              ),
              if (flagged.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Icon(Icons.flag_outlined, size: 48, color: scheme.outline),
                      const SizedBox(height: 12),
                      Text(
                        'No repairs have been flagged yet.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Open a repair and use its Flags tab to add a colour and note.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: scheme.outline),
                      ),
                    ],
                  ),
                )
              else if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      'No flagged repairs match this search.',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                  child: Text(
                    '$flagCount flag${flagCount == 1 ? '' : 's'} across '
                    '${flagged.length} repair${flagged.length == 1 ? '' : 's'}',
                    style: TextStyle(
                        fontSize: 12.5, color: scheme.onSurfaceVariant),
                  ),
                ),
                for (final job in shown)
                  _FlaggedJobCard(
                    job: job,
                    flags: flagsByJob[job['id'] as int] ?? const [],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            RepairDetailScreen(job: job, initialTab: 3),
                      ),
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

class _FlaggedJobCard extends StatelessWidget {
  const _FlaggedJobCard({
    required this.job,
    required this.flags,
    required this.onTap,
  });

  final Map<String, dynamic> job;
  final List<Map<String, dynamic>> flags;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final customer =
        ((job['customers'] as Map?)?['name'] ?? '').toString().trim();
    final status = '${job['status'] ?? ''}';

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
                RepairStatusChip(status: status, dense: true),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, color: scheme.outline),
              ],
            ),
            const SizedBox(height: 8),
            for (final flag in flags)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: colorFromHex('${flag['color']}'),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        flagNoteText(flag),
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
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
