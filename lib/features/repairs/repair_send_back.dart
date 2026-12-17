import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../common/widgets.dart';
import '../data/data.dart';
import 'repair_widgets.dart';

/// Marks an open repair as returned: return date, who collected it, the
/// money taken and who took it, what was repaired and the return notes.
class RepairSendBackForm extends ConsumerStatefulWidget {
  const RepairSendBackForm({super.key, required this.job});

  final Map<String, dynamic> job;

  @override
  ConsumerState<RepairSendBackForm> createState() => _RepairSendBackFormState();
}

class _RepairSendBackFormState extends ConsumerState<RepairSendBackForm> {
  final _date = TextEditingController();
  final _collectedBy = TextEditingController();
  final _notes = TextEditingController();
  final _returnNotes = TextEditingController();
  final _money = TextEditingController();
  final _receivedBy = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final job = widget.job;
    _date.text = '${job['returned_at'] ?? ''}'.trim().isEmpty
        ? DateField.format(DateTime.now())
        : '${job['returned_at']}';
    _collectedBy.text = '${job['collected_by'] ?? ''}';
    _notes.text = '${job['repair_notes'] ?? ''}';
    _returnNotes.text = '${job['return_notes'] ?? ''}';
    _money.text = repairAmountText(job['money_received']);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final saved = '${job['money_received_by'] ?? ''}'.trim();
      if (saved.isNotEmpty) {
        _receivedBy.text = saved;
        return;
      }
      final profile = ref.read(profileProvider).maybeWhen(
            data: (row) => row,
            orElse: () => null,
          );
      final name =
          '${profile?['display_name'] ?? profile?['username'] ?? ''}'.trim();
      if (name.isNotEmpty) _receivedBy.text = name;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _date,
      _collectedBy,
      _notes,
      _returnNotes,
      _money,
      _receivedBy,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_date.text.trim().isEmpty) {
      showSnack(context, 'Date sent back is required.', error: true);
      return;
    }
    double? money;
    if (_money.text.trim().isNotEmpty) {
      money = double.tryParse(_money.text.trim());
      if (money == null) {
        showSnack(context, 'Money received must be a number.', error: true);
        return;
      }
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repairSentBack(
        id: widget.job['id'] as int,
        returnedAt: _date.text.trim(),
        collectedBy: _collectedBy.text.trim(),
        notes: _notes.text.trim(),
        returnNotes: _returnNotes.text.trim(),
        moneyReceived: money,
        receivedBy: _receivedBy.text.trim(),
      );
      ref.invalidate(repairsProvider);
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(
          content: Text('${widget.job['job_number']} sent back.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, errorMessage(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Send it back',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const RepairSectionTitle('Return', top: 8),
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DateField(controller: _date, label: 'Sent back on *'),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _collectedBy,
                          decoration: const InputDecoration(
                              labelText: 'Collected by (optional)'),
                        ),
                      ],
                    ),
                  ),
                  const RepairSectionTitle('Money'),
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _money,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Money received (optional)'),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _receivedBy,
                          decoration: const InputDecoration(
                              labelText: 'Received by (optional)'),
                        ),
                      ],
                    ),
                  ),
                  const RepairSectionTitle('Notes'),
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _notes,
                          maxLines: 3,
                          decoration: const InputDecoration(
                              labelText: 'Repair notes - what was repaired (optional)'),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _returnNotes,
                          maxLines: 2,
                          decoration: const InputDecoration(
                              labelText: 'Return notes (optional)'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Mark as sent back'),
          ),
        ],
      ),
    );
  }
}
