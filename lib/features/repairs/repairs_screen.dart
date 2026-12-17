import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout.dart';
import '../common/widgets.dart';
import '../data/data.dart';
import 'repair_detail_screen.dart';
import 'repair_filters.dart';
import 'repair_form_screen.dart';
import 'repair_widgets.dart';

/// Repairs tab: every repair job with search, quick state chips, the full
/// filter sheet and the New repair button. Every member can add, edit,
/// send back, flag and delete jobs.
class RepairsScreen extends ConsumerStatefulWidget {
  const RepairsScreen({super.key});

  @override
  ConsumerState<RepairsScreen> createState() => _RepairsScreenState();
}

const _quickFilters = ['All', 'In repair', 'Sent back', 'Cancelled'];

class _RepairsScreenState extends ConsumerState<RepairsScreen> {
  RepairFilter _filter = defaultRepairFilter;

  RepairFilter _change({
    String? query,
    String? state,
    String? status,
    String? itemType,
    String? money,
    String? dateFrom,
    String? dateTo,
    bool? flaggedOnly,
  }) =>
      (
        query: query ?? _filter.query,
        state: state ?? _filter.state,
        status: status ?? _filter.status,
        itemType: itemType ?? _filter.itemType,
        money: money ?? _filter.money,
        dateFrom: dateFrom ?? _filter.dateFrom,
        dateTo: dateTo ?? _filter.dateTo,
        flaggedOnly: flaggedOnly ?? _filter.flaggedOnly,
      );

  void _clearSheetFilters() {
    setState(() => _filter = _change(
          state: 'All',
          status: 'All',
          itemType: 'All',
          money: 'All',
          dateFrom: '',
          dateTo: '',
          flaggedOnly: false,
        ));
  }

  Future<void> _openFilters() async {
    final result = await showAppSheet<RepairFilter>(
      context: context,
      title: 'Filter repairs',
      heightFraction: 0.9,
      builder: (sheetContext) => _RepairsFilterSheet(initial: _filter),
    );
    if (result == null) return;
    setState(() => _filter = result);
  }

  Set<int> _flaggedRepairIds() {
    final flags = ref.watch(flagsProvider).maybeWhen(
        data: (value) => value, orElse: () => const <Map<String, dynamic>>[]);
    return {
      for (final flag in flags)
        if (flag['repair_id'] is int) flag['repair_id'] as int,
    };
  }

  Future<void> _openNew() {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const RepairFormScreen()),
    );
  }

  Future<void> _openJob(Map<String, dynamic> job) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => RepairDetailScreen(job: job)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repairs = ref.watch(repairsProvider);
    final flaggedIds = _flaggedRepairIds();
    final scheme = Theme.of(context).colorScheme;
    final active = repairFilterCount(_filter);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: SearchField(
                  hint: 'Search customer, job number, model, serial or note',
                  onChanged: (value) => setState(
                      () => _filter = _change(query: value.trim().toLowerCase())),
                ),
              ),
              const SizedBox(width: 8),
              if (isPhoneLayout(context))
                IconButton(
                  tooltip: 'Filters',
                  onPressed: _openFilters,
                  icon: Badge(
                    isLabelVisible: active > 0,
                    label: Text('$active'),
                    child: const Icon(Icons.filter_list, size: 22),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: _openFilters,
                  icon: Badge(
                    isLabelVisible: active > 0,
                    label: Text('$active'),
                    child: const Icon(Icons.filter_list, size: 20),
                  ),
                  label: const Text('Filters'),
                ),
              if (active > 0)
                IconButton(
                  tooltip: 'Clear filters',
                  icon: Icon(Icons.close, size: 20, color: scheme.error),
                  onPressed: _clearSheetFilters,
                ),
            ],
          ),
        ),
        repairs.maybeWhen(
          data: (rows) => SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
              itemCount: _quickFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final label = _quickFilters[index];
                final selected =
                    _filter.state == label && _filter.status == 'All';
                final count = filterRepairJobs(
                  rows,
                  filter: _change(state: label, status: 'All'),
                  flaggedIds: flaggedIds,
                ).length;
                return ChoiceChip(
                  label: Text('$label ($count)'),
                  selected: selected,
                  onSelected: (_) => setState(() =>
                      _filter = _change(state: label, status: 'All')),
                  selectedColor: scheme.primary,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  backgroundColor: context.colors.isDark
                      ? context.colors.quietFill
                      : scheme.surface,
                  side: BorderSide(color: scheme.outlineVariant),
                );
              },
            ),
          ),
          orElse: () => const SizedBox(height: 10),
        ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: repairs.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => EmptyState(
                      icon: Icons.error_outline,
                      message: errorMessage(error),
                      onRetry: () => ref.invalidate(repairsProvider)),
                  data: (rows) {
                    final filtered = filterRepairJobs(
                      rows,
                      filter: _filter,
                      flaggedIds: flaggedIds,
                    );
                    if (rows.isEmpty) {
                      return const EmptyState(
                          icon: Icons.build_outlined,
                          message: 'No repair jobs recorded yet.');
                    }
                    if (filtered.isEmpty) {
                      return EmptyState(
                        icon: Icons.filter_alt_off_outlined,
                        message: 'Nothing matches these filters.',
                        actionLabel: 'Clear filters',
                        onAction: _clearSheetFilters,
                      );
                    }
                    return AppRefresh(
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
                        itemCount: filtered.length + 1,
                        itemBuilder: (context, index) {
                          if (index == filtered.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Center(
                                child: Text(
                                  '${filtered.length} repair'
                                  '${filtered.length == 1 ? '' : 's'}',
                                  style: TextStyle(
                                      fontSize: 12.5,
                                      color: scheme.onSurfaceVariant),
                                ),
                              ),
                            );
                          }
                          final job = filtered[index];
                          return RepairJobCard(
                            job: job,
                            onTap: () => _openJob(job),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                right: 16,
                bottom: 16,
                child: AppFab(
                  tooltip: 'New repair',
                  onPressed: _openNew,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// filters
// ---------------------------------------------------------------------------

/// Every filter the repairs list understands: state, exact status, item
/// kind, whether money came back, the received-date range and flagged jobs.
class _RepairsFilterSheet extends StatefulWidget {
  const _RepairsFilterSheet({required this.initial});

  final RepairFilter initial;

  @override
  State<_RepairsFilterSheet> createState() => _RepairsFilterSheetState();
}

class _RepairsFilterSheetState extends State<_RepairsFilterSheet> {
  late final TextEditingController _from;
  late final TextEditingController _to;
  late String _state;
  late String _status;
  late String _itemType;
  late String _money;
  late bool _flaggedOnly;

  static const _states = ['All', 'In repair', 'Sent back', 'Cancelled'];
  static const _itemTypes = {
    'All': 'All items',
    'machine': 'Machines',
    'probe': 'Probes',
    'printer': 'Printers',
    'other': 'Other items',
  };
  static const _moneyOptions = ['All', 'Received', 'Not received'];

  @override
  void initState() {
    super.initState();
    _from = TextEditingController(text: widget.initial.dateFrom);
    _to = TextEditingController(text: widget.initial.dateTo);
    _state = widget.initial.state;
    _status = widget.initial.status;
    _itemType = widget.initial.itemType;
    _money = widget.initial.money;
    _flaggedOnly = widget.initial.flaggedOnly;
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _apply() {
    Navigator.pop(context, (
      query: widget.initial.query,
      state: _state,
      status: _status,
      itemType: _itemType,
      money: _money,
      dateFrom: _from.text.trim(),
      dateTo: _to.text.trim(),
      flaggedOnly: _flaggedOnly,
    ));
  }

  void _reset() {
    setState(() {
      _state = 'All';
      _status = 'All';
      _itemType = 'All';
      _money = 'All';
      _flaggedOnly = false;
      _from.clear();
      _to.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + keyboard),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Filter repairs',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              TextButton(onPressed: _reset, child: const Text('Reset')),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const RepairSectionTitle('Received between', top: 8),
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DateField(controller: _from, label: 'From date'),
                        const SizedBox(height: 14),
                        DateField(controller: _to, label: 'To date'),
                      ],
                    ),
                  ),
                  const RepairSectionTitle('Show'),
                  DropdownButtonFormField<String>(
                    initialValue: _state,
                    decoration: const InputDecoration(labelText: 'State'),
                    items: [
                      for (final value in _states)
                        DropdownMenuItem(
                          value: value,
                          child: Text(value == 'All' ? 'All repairs' : value),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _state = value ?? 'All'),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: const InputDecoration(labelText: 'Exact status'),
                    items: [
                      const DropdownMenuItem(
                          value: 'All', child: Text('Any status')),
                      for (final value in kRepairStatuses)
                        DropdownMenuItem(value: value, child: Text(value)),
                    ],
                    onChanged: (value) =>
                        setState(() => _status = value ?? 'All'),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _itemType,
                    decoration: const InputDecoration(labelText: 'Item type'),
                    items: [
                      for (final option in _itemTypes.entries)
                        DropdownMenuItem(
                            value: option.key, child: Text(option.value)),
                    ],
                    onChanged: (value) =>
                        setState(() => _itemType = value ?? 'All'),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _money,
                    decoration: const InputDecoration(labelText: 'Money'),
                    items: [
                      for (final value in _moneyOptions)
                        DropdownMenuItem(
                          value: value,
                          child: Text(switch (value) {
                            'All' => 'Any',
                            'Received' => 'Money received',
                            _ => 'No money recorded',
                          }),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _money = value ?? 'All'),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Flagged only',
                        style: TextStyle(fontSize: 14)),
                    value: _flaggedOnly,
                    onChanged: (value) =>
                        setState(() => _flaggedOnly = value),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _apply, child: const Text('Apply filters')),
        ],
      ),
    );
  }
}
