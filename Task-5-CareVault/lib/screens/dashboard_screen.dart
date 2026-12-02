import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/carevault_models.dart';
import '../state/carevault_scope.dart';
import '../widgets/vitals_trend_chart.dart';
import 'diagnostics_screen.dart';

/// Home clinical dashboard: Dose reminder, Vitals graph, REST Advisory & ICE card.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenMedsTab,
  });

  final VoidCallback onOpenMedsTab;

  Future<void> _showAddVitalDialog(BuildContext context) async {
    final result = await showDialog<
        ({
          VitalType type,
          double primary,
          double? secondary,
          String note,
        })>(
      context: context,
      builder: (_) => const _AddVitalDialog(),
    );

    if (result == null || !context.mounted) return;
    await CareVaultScope.of(context).store.addVitalReading(
          type: result.type,
          primaryValue: result.primary,
          secondaryValue: result.secondary,
          note: result.note,
        );
    if (context.mounted) {
      showCareVaultSnackBar(
        context,
        message: 'Logged ${result.type.label} reading.',
      );
    }
  }

  void _showJsonDialog(BuildContext context, HealthAdvisory advisory) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('REST API JSON Payload'),
        content: SingleChildScrollView(
          child: SelectableText(
            advisory.rawJson,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = CareVaultScope.of(context).store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final session = store.session;
        final nextMed = store.nextDueMedication;
        final latestBp = store.latestBloodPressure;
        final advisory = store.advisory;

        return SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, ${session?.displayName ?? 'Patient'}',
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: CareVaultTheme.textPrimary,
                              ),
                            ),
                            Text(
                              '${store.config.appTitle} • ${store.cloudRepository.backendLabel}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: CareVaultTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'System Diagnostics & Profiling',
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const DiagnosticsScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.analytics_outlined),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        color: CareVaultTheme.primary,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.notifications_active_outlined,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      nextMed != null && !nextMed.takenToday
                                          ? 'Next Scheduled Dose'
                                          : 'Today\'s Schedule Complete',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${store.takenMedsCount}/${store.activeMedsCount} Taken',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (nextMed != null) ...[
                                const SizedBox(height: 10),
                                Text(
                                  '${nextMed.name} (${nextMed.dosage})',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${nextMed.slot.label} • ${nextMed.frequencyLabel}',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: () async {
                                        await store.toggleDoseTaken(nextMed.id);
                                      },
                                      icon: Icon(
                                        nextMed.takenToday
                                            ? Icons.check_circle
                                            : Icons.check,
                                        size: 17,
                                      ),
                                      label: Text(
                                        nextMed.takenToday
                                            ? 'Dose Taken'
                                            : 'Mark Taken',
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () async {
                                        await store
                                            .sendDoseReminderNotification(
                                          nextMed,
                                        );
                                        if (context.mounted) {
                                          showCareVaultSnackBar(
                                            context,
                                            message:
                                                'Reminder dispatched for ${nextMed.name}.',
                                          );
                                        }
                                      },
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(
                                          color: Colors.white54,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.alarm_add_outlined,
                                        size: 17,
                                      ),
                                      label: const Text('Send Alert'),
                                    ),
                                    TextButton(
                                      onPressed: onOpenMedsTab,
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('View All →'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Vitals & BP Trend',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: CareVaultTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  FilledButton.tonalIcon(
                                    onPressed: () =>
                                        _showAddVitalDialog(context),
                                    icon: const Icon(Icons.add, size: 17),
                                    label: const Text('Log Vital'),
                                  ),
                                ],
                              ),
                              if (latestBp != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Latest BP: ${latestBp.formattedValue} • ${latestBp.clinicalStatus}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: latestBp.isElevatedAlert
                                        ? CareVaultTheme.warning
                                        : CareVaultTheme.healthy,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              VitalsTrendChart(readings: store.bpSeries),
                              const Divider(height: 18),
                              ...store.vitals.take(4).map((vital) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      Icon(
                                        vital.type.icon,
                                        size: 20,
                                        color: vital.isElevatedAlert
                                            ? CareVaultTheme.warning
                                            : CareVaultTheme.primary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              vital.type.label,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            if (vital.note.isNotEmpty)
                                              Text(
                                                vital.note,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: CareVaultTheme
                                                      .textSecondary,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        vital.formattedValue,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete vital',
                                        onPressed: () =>
                                            store.deleteVitalReading(vital.id),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                          color: CareVaultTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (advisory != null)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.tips_and_updates_outlined,
                                      color: CareVaultTheme.secondary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Daily Wellness Advisory (${advisory.sourceLabel})',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Inspect JSON Payload',
                                      onPressed: () =>
                                          _showJsonDialog(context, advisory),
                                      icon: const Icon(
                                        Icons.data_object,
                                        size: 18,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Refresh tip',
                                      onPressed: store.isFetchingTip
                                          ? null
                                          : store.refreshHealthAdvisory,
                                      icon: const Icon(Icons.refresh, size: 18),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  advisory.advice,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: CareVaultTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: CareVaultTheme.danger
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  session?.bloodGroup ?? 'O+',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: CareVaultTheme.danger,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Emergency ICE Contact Card',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      'ICE: ${session?.emergencyContact ?? '+91 98400 11223'} • GPS ${store.currentLocation.formattedCoords}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: CareVaultTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AddVitalDialog extends StatefulWidget {
  const _AddVitalDialog();

  @override
  State<_AddVitalDialog> createState() => _AddVitalDialogState();
}

class _AddVitalDialogState extends State<_AddVitalDialog> {
  final _formKey = GlobalKey<FormState>();
  final _primaryCtrl = TextEditingController();
  final _secondaryCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  VitalType _selectedType = VitalType.bloodPressure;

  @override
  void dispose() {
    _primaryCtrl.dispose();
    _secondaryCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isBp = _selectedType == VitalType.bloodPressure;
    return AlertDialog(
      title: const Text('Log Vital Measurement'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<VitalType>(
                  initialValue: _selectedType,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Vital Metric'),
                  items: VitalType.values
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(
                            t.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedType = val);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _primaryCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: isBp
                        ? 'Systolic (mmHg) *'
                        : '${_selectedType.label} (${_selectedType.unit}) *',
                  ),
                  validator: (v) {
                    final numVal = double.tryParse(v ?? '');
                    if (numVal == null || numVal <= 0) {
                      return 'Enter a valid reading.';
                    }
                    return null;
                  },
                ),
                if (isBp) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _secondaryCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Diastolic (mmHg) *',
                    ),
                    validator: (v) {
                      final numVal = double.tryParse(v ?? '');
                      if (numVal == null || numVal <= 0) {
                        return 'Enter diastolic value.';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'e.g., Post evening walk',
                  ),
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
                type: _selectedType,
                primary: double.parse(_primaryCtrl.text.trim()),
                secondary:
                    isBp ? double.tryParse(_secondaryCtrl.text.trim()) : null,
                note: _noteCtrl.text.trim(),
              ));
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: CareVaultTheme.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save Reading'),
        ),
      ],
    );
  }
}
