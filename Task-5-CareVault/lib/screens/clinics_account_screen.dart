import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../state/carevault_scope.dart';
import 'diagnostics_screen.dart';

/// Clinic GPS directory, custom clinic saving, Cloud Sync & Account Profile.
class ClinicsAccountScreen extends StatelessWidget {
  const ClinicsAccountScreen({super.key});

  Future<void> _showAddClinicDialog(BuildContext context) async {
    final result = await showDialog<
        ({
          String name,
          String specialty,
          String address,
          String phone,
          bool emergency,
        })>(
      context: context,
      builder: (_) => const _AddClinicDialog(),
    );

    if (result == null || !context.mounted) return;
    await CareVaultScope.of(context).store.addCustomClinic(
          name: result.name,
          specialty: result.specialty,
          address: result.address,
          phone: result.phone,
          isEmergencyReady: result.emergency,
        );
    if (context.mounted) {
      showCareVaultSnackBar(
        context,
        message: 'Saved clinic "${result.name}".',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = CareVaultScope.of(context).store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final session = store.session;
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Clinics & Cloud Profile',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: CareVaultTheme.textPrimary,
                          ),
                        ),
                        Text(
                          'Live GPS clinic checkpoints & Firebase/Local sync',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: CareVaultTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _showAddClinicDialog(context),
                    icon: const Icon(Icons.add_location_alt_outlined, size: 17),
                    label: const Text('Add Clinic'),
                  ),
                ],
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
                          CircleAvatar(
                            backgroundColor:
                                CareVaultTheme.primary.withValues(alpha: 0.14),
                            child: Text(
                              (session?.displayName.isNotEmpty ?? false)
                                  ? session!.displayName[0].toUpperCase()
                                  : 'C',
                              style: const TextStyle(
                                color: CareVaultTheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  session?.displayName ?? 'CareVault User',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${session?.email ?? ''} • UID: ${session?.uid ?? ''}',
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
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar: const Icon(
                              Icons.cloud_done_outlined,
                              size: 16,
                            ),
                            label: Text(store.cloudRepository.backendLabel),
                          ),
                          Chip(
                            avatar: const Icon(Icons.bloodtype_outlined, size: 16),
                            label: Text('Blood: ${session?.bloodGroup ?? 'O+'}'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const DiagnosticsScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.analytics_outlined, size: 17),
                            label: const Text('Diagnostics & Profiler'),
                          ),
                          OutlinedButton.icon(
                            onPressed: store.signOut,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: CareVaultTheme.danger,
                            ),
                            icon: const Icon(Icons.logout, size: 17),
                            label: const Text('Sign Out'),
                          ),
                        ],
                      ),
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
                      const Text(
                        'Live GPS Coordinates & Emergency Check-In',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${store.currentLocation.label} (${store.currentLocation.formattedCoords})',
                        style: const TextStyle(
                          fontSize: 13,
                          color: CareVaultTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: store.isDetectingGps
                            ? null
                            : () async {
                                final err = await store.detectLiveGps();
                                if (!context.mounted) return;
                                showCareVaultSnackBar(
                                  context,
                                  message: err ??
                                      'GPS Updated: ${store.currentLocation.formattedCoords}',
                                  isError: err != null,
                                );
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: CareVaultTheme.primary,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.my_location, size: 18),
                        label: Text(
                          store.isDetectingGps
                              ? 'Detecting GPS...'
                              : 'Detect Live GPS Coordinates',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Saved Clinics & Pharmacies',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: CareVaultTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ...store.clinics.map((clinic) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: CareVaultTheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: CareVaultTheme.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: Icon(
                        clinic.isEmergencyReady
                            ? Icons.local_hospital
                            : Icons.local_pharmacy_outlined,
                        color: clinic.isEmergencyReady
                            ? CareVaultTheme.danger
                            : CareVaultTheme.primary,
                      ),
                      title: Text(
                        clinic.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        '${clinic.specialty}\n${clinic.address} • ${clinic.phone}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      isThreeLine: true,
                      trailing: clinic.isCustom
                          ? IconButton(
                              tooltip: 'Delete clinic',
                              onPressed: () => store.deleteClinic(clinic.id),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: CareVaultTheme.danger,
                                size: 19,
                              ),
                            )
                          : null,
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _AddClinicDialog extends StatefulWidget {
  const _AddClinicDialog();

  @override
  State<_AddClinicDialog> createState() => _AddClinicDialogState();
}

class _AddClinicDialogState extends State<_AddClinicDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _specCtrl = TextEditingController(text: 'Family Clinic & Pharmacy');
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController(text: '+91 98400 22334');
  bool _emergency = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _specCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Clinic or Pharmacy'),
      content: SizedBox(
        width: 430,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Clinic Name *'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter clinic name.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _specCtrl,
                  decoration: const InputDecoration(labelText: 'Specialty'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressCtrl,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'Street / Area *'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter address.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('24x7 Emergency Care'),
                  value: _emergency,
                  onChanged: (v) => setState(() => _emergency = v),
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
                specialty: _specCtrl.text.trim(),
                address: _addressCtrl.text.trim(),
                phone: _phoneCtrl.text.trim(),
                emergency: _emergency,
              ));
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: CareVaultTheme.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save Clinic'),
        ),
      ],
    );
  }
}
