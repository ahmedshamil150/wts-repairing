import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../common/pickers.dart';
import '../common/widgets.dart';
import '../data/data.dart';
import 'repair_filters.dart';
import 'repair_widgets.dart';

/// Full new / edit repair form, split into five tabs: Customer, Problem,
/// Items, Money and Return. Every field of a repair job (and every item
/// field) is editable here by every team member.
class RepairFormScreen extends ConsumerStatefulWidget {
  const RepairFormScreen({super.key, this.job, this.initialTab = 0});

  final Map<String, dynamic>? job;
  final int initialTab;

  @override
  ConsumerState<RepairFormScreen> createState() => _RepairFormScreenState();
}

class _RepairFormScreenState extends ConsumerState<RepairFormScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  late final TextEditingController _customer;
  late final TextEditingController _contact;
  late final TextEditingController _receivedAt;
  late final TextEditingController _deliveredBy;
  late final TextEditingController _problem;
  late final TextEditingController _accessories;
  late final TextEditingController _condition;
  late final TextEditingController _estimated;
  late final TextEditingController _finalCost;
  late final TextEditingController _repairNotes;
  late final TextEditingController _returnedAt;
  late final TextEditingController _collectedBy;
  late final TextEditingController _returnNotes;
  late final TextEditingController _money;
  late final TextEditingController _receivedBy;
  late String _status;
  late final List<_RepairLine> _lines;
  bool _saving = false;

  bool get _isEdit => widget.job != null;

  @override
  void initState() {
    super.initState();
    _tab = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 4),
    );
    final job = widget.job;
    _customer = TextEditingController(
        text: ((job?['customers'] as Map?)?['name'] ?? '').toString());
    _contact = TextEditingController(text: '${job?['customer_contact'] ?? ''}');
    _receivedAt = TextEditingController(
        text: job == null
            ? DateField.format(DateTime.now())
            : '${job['received_at'] ?? ''}');
    _deliveredBy =
        TextEditingController(text: '${job?['delivered_by'] ?? ''}');
    _problem =
        TextEditingController(text: '${job?['problem_description'] ?? ''}');
    _accessories =
        TextEditingController(text: '${job?['accessories_received'] ?? ''}');
    _condition =
        TextEditingController(text: '${job?['condition_on_arrival'] ?? ''}');
    _estimated =
        TextEditingController(text: repairAmountText(job?['estimated_cost']));
    _finalCost =
        TextEditingController(text: repairAmountText(job?['final_cost']));
    _repairNotes =
        TextEditingController(text: '${job?['repair_notes'] ?? ''}');
    _returnedAt =
        TextEditingController(text: '${job?['returned_at'] ?? ''}');
    _collectedBy =
        TextEditingController(text: '${job?['collected_by'] ?? ''}');
    _returnNotes =
        TextEditingController(text: '${job?['return_notes'] ?? ''}');
    _money =
        TextEditingController(text: repairAmountText(job?['money_received']));
    _receivedBy =
        TextEditingController(text: '${job?['money_received_by'] ?? ''}');
    final savedStatus = '${job?['status'] ?? 'Received'}';
    _status = kRepairStatuses.contains(savedStatus) ? savedStatus : 'Received';
    _lines = [
      if (job != null)
        for (final item in repairJobItems(job))
          _RepairLine(
            id: item['id'] as int?,
            type: _repairType('${item['equipment_type'] ?? 'machine'}'),
            model: '${item['name_model'] ?? ''}',
            serial: '${item['serial_number'] ?? ''}',
            quantity: (item['quantity'] as num? ?? 1).toInt(),
            notes: '${item['notes'] ?? ''}',
          ),
    ];
  }

  static String _repairType(String value) =>
      const {'machine', 'probe', 'printer', 'other'}.contains(value)
          ? value
          : 'other';

  @override
  void dispose() {
    _tab.dispose();
    for (final c in [
      _customer,
      _contact,
      _receivedAt,
      _deliveredBy,
      _problem,
      _accessories,
      _condition,
      _estimated,
      _finalCost,
      _repairNotes,
      _returnedAt,
      _collectedBy,
      _returnNotes,
      _money,
      _receivedBy,
    ]) {
      c.dispose();
    }
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  void _fail(String message, int tab) {
    _tab.animateTo(tab);
    showSnack(context, message, error: true);
  }

  double? _amount(TextEditingController controller, String label) {
    final text = controller.text.trim().replaceAll(',', '');
    if (text.isEmpty) return null;
    final value = double.tryParse(text);
    if (value == null) {
      _fail('$label must be a number.', 3);
      throw const _StopSave();
    }
    return value;
  }

  Future<void> _addStockItem() async {
    final stock = ref.read(allItemsProvider).maybeWhen(
          data: (rows) => withoutMissing(
            rows,
            ref.read(missingItemKeysProvider).maybeWhen(
                  data: (keys) => keys,
                  orElse: () => const <String>{},
                ),
          ),
          orElse: () => const <InventoryItem>[],
        );
    final picked = await showPickItem(context, items: stock);
    if (picked == null || !mounted) return;
    final type = picked.kind == 'part' ? 'other' : picked.kind;
    setState(() {
      _lines.add(_RepairLine(
        type: type,
        model: '${picked.code}  ${picked.name}',
        serial: picked.serial ?? '',
      ));
    });
  }

  void _addOutsideItem() {
    setState(() => _lines.add(_RepairLine(type: 'machine')));
  }

  Future<void> _save() async {
    if (_customer.text.trim().isEmpty) {
      _fail('Name of the person who sent it is required.', 0);
      return;
    }
    if (_receivedAt.text.trim().isEmpty) {
      _fail('Received date is required.', 0);
      return;
    }
    if (_lines.isEmpty) {
      _fail('Add at least one item (from stock or outside).', 2);
      return;
    }
    final items = <Map<String, dynamic>>[];
    for (var i = 0; i < _lines.length; i++) {
      final line = _lines[i];
      final model = line.model.text.trim();
      if (model.isEmpty) {
        _fail('Item ${i + 1} needs a model.', 2);
        return;
      }
      final qtyText = line.qty.text.trim();
      final quantity = int.tryParse(qtyText);
      if (quantity == null || quantity < 1) {
        _fail('Item ${i + 1} quantity must be a whole number of 1 or more.', 2);
        return;
      }
      final serial = line.serial.text.trim();
      items.add({
        if (line.id != null) 'id': line.id,
        'type': line.type,
        'model': model,
        if (serial.isNotEmpty) 'serial': serial,
        'quantity': quantity,
        'notes': line.notes.text.trim(),
      });
    }

    double? estimated;
    double? finalCost;
    double? money;
    try {
      estimated = _amount(_estimated, 'Estimated cost');
      finalCost = _amount(_finalCost, 'Final cost');
      money = _amount(_money, 'Money received');
    } on _StopSave {
      return;
    }

    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      if (_isEdit) {
        final id = widget.job!['id'] as int;
        await updateRepair(
          id: id,
          customerName: _customer.text.trim(),
          contact: _contact.text.trim(),
          receivedAt: _receivedAt.text.trim(),
          problem: _problem.text.trim(),
          deliveredBy: _deliveredBy.text.trim(),
          accessories: _accessories.text.trim(),
          condition: _condition.text.trim(),
          estimatedCost: estimated,
          finalCost: finalCost,
          repairNotes: _repairNotes.text.trim(),
          status: _status,
          returnedAt: _returnedAt.text.trim(),
          collectedBy: _collectedBy.text.trim(),
          returnNotes: _returnNotes.text.trim(),
          moneyReceived: money,
          receivedBy: _receivedBy.text.trim(),
          items: items,
        );
      } else {
        await createRepair(
          customerName: _customer.text.trim(),
          contact: _contact.text.trim(),
          receivedAt: _receivedAt.text.trim(),
          problem: _problem.text.trim(),
          deliveredBy: _deliveredBy.text.trim(),
          accessories: _accessories.text.trim(),
          condition: _condition.text.trim(),
          estimatedCost: estimated,
          finalCost: finalCost,
          repairNotes: _repairNotes.text.trim(),
          status: _status,
          returnedAt: _returnedAt.text.trim(),
          collectedBy: _collectedBy.text.trim(),
          returnNotes: _returnNotes.text.trim(),
          moneyReceived: money,
          receivedBy: _receivedBy.text.trim(),
          items: items,
        );
      }
      ref.invalidate(repairsProvider);
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(SnackBar(
        content: Text(_isEdit
            ? '${widget.job!['job_number']} updated.'
            : 'Repair recorded for ${_customer.text.trim()}.'),
      ));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, errorMessage(error), error: true);
    }
  }

  Future<void> _delete() async {
    final job = widget.job;
    if (job == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${job['job_number']}?'),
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
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await deleteRepair(job['id'] as int);
      ref.invalidate(repairsProvider);
      if (!mounted) return;
      navigator.popUntil((route) => route.isFirst);
      messenger.showSnackBar(
          SnackBar(content: Text('${job['job_number']} deleted.')));
    } catch (error) {
      if (!mounted) return;
      showSnack(context, errorMessage(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final customerNames = ref.watch(customersProvider).maybeWhen(
          data: (rows) => rows.map((r) => r['name'].toString()).toList(),
          orElse: () => const <String>[],
        );
    final stock = ref.watch(allItemsProvider).maybeWhen(
          data: (rows) => withoutMissing(
            rows,
            ref.watch(missingItemKeysProvider).maybeWhen(
                  data: (keys) => keys,
                  orElse: () => const <String>{},
                ),
          ),
          orElse: () => const <InventoryItem>[],
        );
    final profile = ref.watch(profileProvider).maybeWhen(
          data: (row) => row,
          orElse: () => null,
        );
    final enteredBy = _isEdit
        ? _actorName(widget.job!)
        : '${profile?['display_name'] ?? profile?['username'] ?? ''}'.trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit ${widget.job!['job_number']}' : 'New repair'),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Delete repair',
              icon: Icon(Icons.delete_outline, color: scheme.error),
              onPressed: _saving ? null : _delete,
            ),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Customer'),
            Tab(text: 'Problem'),
            Tab(text: 'Items'),
            Tab(text: 'Money'),
            Tab(text: 'Return'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _customerTab(context, customerNames, enteredBy),
          _problemTab(context),
          _itemsTab(context, stock),
          _moneyTab(context),
          _returnTab(context),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isEdit ? 'Save changes' : 'Save repair'),
          ),
        ),
      ),
    );
  }

  String _actorName(Map<String, dynamic> job) {
    final actor = job['profiles'];
    if (actor is! Map) return '';
    return '${actor['display_name'] ?? actor['username'] ?? ''}'.trim();
  }

  Widget _customerTab(BuildContext context, List<String> customerNames,
      String enteredBy) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const RepairSectionTitle('Who sent it', top: 4),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PickyField(
                controller: _customer,
                label: 'Sent by *',
                hint: 'Name of the customer or person',
                options: customerNames,
                pickTitle: 'customers',
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _contact,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Contact'),
              ),
              const SizedBox(height: 14),
              DateField(controller: _receivedAt, label: 'Received on *'),
              const SizedBox(height: 14),
              TextField(
                controller: _deliveredBy,
                decoration: const InputDecoration(
                    labelText: 'Delivered by (optional)'),
              ),
            ],
          ),
        ),
        const RepairSectionTitle('Record'),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              if (_isEdit)
                RepairKeyValue(
                    label: 'Job number',
                    value: '${widget.job!['job_number'] ?? ''}'),
              RepairKeyValue(
                label: 'Entered by',
                value: enteredBy,
                empty: _isEdit ? 'Unknown' : 'You',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _problemTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const RepairSectionTitle('Status', top: 4),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: DropdownButtonFormField<String>(
            key: ValueKey('status-$_status'),
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Status'),
            items: [
              for (final value in kRepairStatuses)
                DropdownMenuItem(value: value, child: Text(value)),
            ],
            onChanged: (value) =>
                setState(() => _status = value ?? 'Received'),
          ),
        ),
        const RepairSectionTitle('Problem & condition'),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _problem,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Problem (optional)'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _accessories,
                decoration: const InputDecoration(
                    labelText: 'Accessories received (optional)'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _condition,
                decoration: const InputDecoration(
                    labelText: 'Condition on arrival (optional)'),
              ),
            ],
          ),
        ),
        const RepairSectionTitle('Repair notes'),
        TextField(
          controller: _repairNotes,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'What was checked / repaired (optional)',
          ),
        ),
      ],
    );
  }

  Widget _itemsTab(BuildContext context, List<InventoryItem> stock) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const RepairSectionTitle('Items *', top: 4),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _addStockItem,
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
                label: const Text('From our stock'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _addOutsideItem,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Outside item'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_lines.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text('No items yet.',
                style: TextStyle(color: scheme.outline, fontSize: 13)),
          )
        else
          for (var index = 0; index < _lines.length; index++)
            _RepairLineCard(
              index: index,
              line: _lines[index],
              onChanged: () => setState(() {}),
              onRemove: () {
                _lines[index].dispose();
                setState(() => _lines.removeAt(index));
              },
            ),
      ],
    );
  }

  Widget _moneyTab(BuildContext context) {
    final charged = _draftAmount(_finalCost) ?? _draftAmount(_estimated) ?? 0;
    final received = _draftAmount(_money) ?? 0;
    final outstanding = charged - received > 0 ? charged - received : 0.0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const RepairSectionTitle('Cost & money', top: 4),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _estimated,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                    labelText: 'Estimated cost (optional)'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _finalCost,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration:
                    const InputDecoration(labelText: 'Final cost (optional)'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _money,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                    labelText: 'Money received (optional)'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _receivedBy,
                decoration: const InputDecoration(
                    labelText: 'Money received by (optional)'),
              ),
            ],
          ),
        ),
        const RepairSectionTitle('Live summary'),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              RepairKeyValue(
                  label: 'Charged (final or estimate)',
                  value: repairAmountText(charged),
                  empty: '0'),
              RepairKeyValue(
                  label: 'Money received',
                  value: repairAmountText(received),
                  empty: '0'),
              RepairKeyValue(
                  label: 'Outstanding',
                  value: repairAmountText(outstanding),
                  empty: '0'),
            ],
          ),
        ),
      ],
    );
  }

  double? _draftAmount(TextEditingController controller) {
    final text = controller.text.trim().replaceAll(',', '');
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  Widget _returnTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const RepairSectionTitle('Return details', top: 4),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DateField(controller: _returnedAt, label: 'Sent back on'),
              const SizedBox(height: 14),
              TextField(
                controller: _collectedBy,
                decoration: const InputDecoration(
                    labelText: 'Collected by (optional)'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _returnNotes,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Return notes (optional)'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Return details and status can be edited at any time, by any team member.',
          style: TextStyle(
              fontSize: 12, color: Theme.of(context).colorScheme.outline),
        ),
        if (_isEdit) ...[
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: _saving ? null : _delete,
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Delete this repair'),
          ),
        ],
      ],
    );
  }
}

class _StopSave implements Exception {
  const _StopSave();
}

class _RepairLine {
  _RepairLine({
    this.id,
    required this.type,
    String model = '',
    String serial = '',
    int quantity = 1,
    String notes = '',
  })  : model = TextEditingController(text: model),
        serial = TextEditingController(text: serial),
        qty = TextEditingController(text: '$quantity'),
        notes = TextEditingController(text: notes);

  /// Database id - set for lines that already exist on the job, null
  /// for a line still being typed.
  final int? id;
  String type;
  final TextEditingController model;
  final TextEditingController serial;
  final TextEditingController qty;
  final TextEditingController notes;

  void dispose() {
    model.dispose();
    serial.dispose();
    qty.dispose();
    notes.dispose();
  }
}

/// One item line's fields - type, model with suggestions, serial,
/// quantity and notes - shared by new and edit repair forms.
class _RepairLineCard extends ConsumerWidget {
  const _RepairLineCard({
    required this.index,
    required this.line,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final _RepairLine line;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final productRows = ref.watch(productsProvider).maybeWhen(
          data: (rows) => rows,
          orElse: () => const <Map<String, dynamic>>[],
        );
    final category = switch (line.type) {
      'machine' => 'Machine',
      'probe' => 'Probe',
      'printer' => 'Printer',
      _ => null,
    };
    final models = [
      for (final row in productRows)
        if (category == null || '${row['category']}' == category)
          '${row['name_model']}',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Item ${index + 1}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurfaceVariant)),
                ),
                IconButton(
                  tooltip: 'Remove this item',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close, size: 18, color: scheme.error),
                  onPressed: onRemove,
                ),
              ],
            ),
            const SizedBox(height: 4),
            DropdownButtonFormField<String>(
              key: ValueKey('repair-type-$index-${line.type}'),
              initialValue: line.type,
              decoration: const InputDecoration(labelText: 'Item type'),
              items: const ['machine', 'probe', 'printer', 'other']
                  .map((t) => DropdownMenuItem(
                      value: t, child: Text(itemKindLabel(t))))
                  .toList(),
              onChanged: (value) {
                line.type = value ?? 'machine';
                onChanged();
              },
            ),
            const SizedBox(height: 14),
            PickyField(
              controller: line.model,
              label: 'Model *',
              options: models,
              pickTitle: 'models',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: line.serial,
              decoration: const InputDecoration(
                  labelText: 'Serial number (optional)'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: line.qty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Quantity'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: line.notes,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Item notes (optional)'),
            ),
          ],
        ),
      ),
    );
  }
}
