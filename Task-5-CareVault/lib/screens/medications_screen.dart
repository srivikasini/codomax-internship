import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/carevault_models.dart';
import '../state/carevault_scope.dart';

/// Medication schedule CRUD, daily adherence tracking, and reminder triggers.
class MedicationsScreen extends StatefulWidget {
  const MedicationsScreen({super.key});

  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  MedicationSlot? _slotFilter;

  Future<void> _showAddMedicationDialog() async {
    final result = await showDialog<
        ({
          String name,
          String dosage,
          String frequency,
          MedicationSlot slot,
          String doctor,
          int stock,
        })>(
      context: context,
      builder: (_) => const _AddMedicationDialog(),
    );

    if (result == null || !mounted) return;
    await CareVaultScope.of(context).store.addMedication(
          name: result.name,
          dosage: result.dosage,
          frequencyLabel: result.frequency,
          slot: result.slot,
          prescribedBy: result.doctor,
          stockCount: result.stock,
        );
    if (mounted) {
      showCareVaultSnackBar(
        context,
        message: 'Added "${result.name}" to your prescription schedule.',
      );
    }
  }

  Future<void> _confirmDelete(Medication med) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Medication?'),
        content: Text(
          'Remove "${med.name}" from your medication schedule? Default prescriptions can be restored anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: CareVaultTheme.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await CareVaultScope.of(context).store.deleteMedication(med.id);
      if (mounted) {
        showCareVaultSnackBar(
          context,
          message: 'Removed "${med.name}" from schedule.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = CareVaultScope.of(context).store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final filtered = _slotFilter == null
            ? store.medications.toList()
            : store.medications.where((m) => m.slot == _slotFilter).toList();
        final ratio = store.activeMedsCount == 0
            ? 0.0
            : store.takenMedsCount / store.activeMedsCount;

        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Meds & Prescriptions',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: CareVaultTheme.textPrimary,
                            ),
                          ),
                          Text(
                            'Track daily doses, tablet stock & custom reminders',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: CareVaultTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _showAddMedicationDialog,
                      icon: const Icon(Icons.add, size: 17),
                      label: const Text('Add Med'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Daily Adherence Progress',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${store.takenMedsCount} of ${store.activeMedsCount} taken',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                color: CareVaultTheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 8,
                            color: CareVaultTheme.primary,
                            backgroundColor: CareVaultTheme.background,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: _slotFilter == null,
                        onSelected: (_) => setState(() => _slotFilter = null),
                      ),
                    ),
                    ...MedicationSlot.values.map(
                      (slot) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(slot.name[0].toUpperCase() +
                              slot.name.substring(1)),
                          selected: _slotFilter == slot,
                          onSelected: (_) => setState(() => _slotFilter = slot),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'No medications in this slot.',
                              style: TextStyle(
                                color: CareVaultTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            FilledButton.tonal(
                              onPressed: store.restoreDefaultMedications,
                              child: const Text('Restore Default Schedule'),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final med = filtered[index];
                          return Opacity(
                            opacity: med.isActive ? 1.0 : 0.6,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            med.slot.icon,
                                            color: CareVaultTheme.primary,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              med.name,
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          if (!med.isActive)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: CareVaultTheme.warning
                                                    .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: const Text(
                                                'Paused',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: CareVaultTheme.warning,
                                                ),
                                              ),
                                            ),
                                          PopupMenuButton<String>(
                                            tooltip: 'Manage medication',
                                            onSelected: (action) {
                                              if (action == 'toggle') {
                                                store.toggleMedicationActive(
                                                    med.id);
                                              } else if (action == 'remind') {
                                                store
                                                    .sendDoseReminderNotification(
                                                  med,
                                                );
                                              } else if (action == 'delete') {
                                                _confirmDelete(med);
                                              }
                                            },
                                            itemBuilder: (_) => [
                                              PopupMenuItem(
                                                value: 'toggle',
                                                child: Text(
                                                  med.isActive
                                                      ? 'Pause Prescription'
                                                      : 'Resume Prescription',
                                                ),
                                              ),
                                              const PopupMenuItem(
                                                value: 'remind',
                                                child: Text('Send Alert Now'),
                                              ),
                                              const PopupMenuItem(
                                                value: 'delete',
                                                child: Text('Delete Medication'),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${med.dosage} • ${med.frequencyLabel}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: CareVaultTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${med.slot.label} • ${med.prescribedBy} • Stock: ${med.stockCount}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: CareVaultTheme.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: FilledButton.tonalIcon(
                                          onPressed: med.isActive
                                              ? () =>
                                                  store.toggleDoseTaken(med.id)
                                              : null,
                                          icon: Icon(
                                            med.takenToday
                                                ? Icons.check_circle
                                                : Icons.radio_button_unchecked,
                                            size: 17,
                                          ),
                                          label: Text(
                                            med.takenToday
                                                ? 'Taken Today'
                                                : 'Mark Taken',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AddMedicationDialog extends StatefulWidget {
  const _AddMedicationDialog();

  @override
  State<_AddMedicationDialog> createState() => _AddMedicationDialogState();
}

class _AddMedicationDialogState extends State<_AddMedicationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _freqCtrl = TextEditingController(text: 'After food');
  final _doctorCtrl = TextEditingController(text: 'Dr. Kavitha Nair');
  final _stockCtrl = TextEditingController(text: '15');
  MedicationSlot _slot = MedicationSlot.morning;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dosageCtrl.dispose();
    _freqCtrl.dispose();
    _doctorCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Medication Schedule'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Medicine Name *',
                    hintText: 'e.g., Azithromycin 500',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter medicine name.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _dosageCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Dosage *',
                    hintText: 'e.g., 500 mg • 1 Tablet',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter dosage.' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<MedicationSlot>(
                  initialValue: _slot,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Schedule Slot'),
                  items: MedicationSlot.values
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _slot = val);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _freqCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Instruction'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _stockCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(labelText: 'Stock'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _doctorCtrl,
                  decoration: const InputDecoration(labelText: 'Prescribed By'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop((
                name: _nameCtrl.text.trim(),
                dosage: _dosageCtrl.text.trim(),
                frequency: _freqCtrl.text.trim(),
                slot: _slot,
                doctor: _doctorCtrl.text.trim(),
                stock: int.tryParse(_stockCtrl.text.trim()) ?? 15,
              ));
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: CareVaultTheme.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save Med'),
        ),
      ],
    );
  }
}
