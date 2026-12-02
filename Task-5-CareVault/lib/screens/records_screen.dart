import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/carevault_models.dart';
import '../state/carevault_scope.dart';
import 'camera_scanner_screen.dart';

/// Digital Prescription & Lab Report Vault with Camera Scanner flow.
class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(MedicalRecord record) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Medical Record?'),
        content: Text('Delete "${record.title}" from your local & cloud vault?'),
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
      await CareVaultScope.of(context).store.deleteMedicalRecord(record.id);
      if (mounted) {
        showCareVaultSnackBar(context, message: 'Removed "${record.title}".');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = CareVaultScope.of(context).store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final records = store.filteredRecords;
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
                            'Health Vault',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: CareVaultTheme.textPrimary,
                            ),
                          ),
                          Text(
                            'Digitized prescriptions, lab panels & scanned docs',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: CareVaultTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const CameraScannerScreen(),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: CareVaultTheme.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.document_scanner_outlined, size: 18),
                      label: const Text('Scan Record'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: store.setRecordSearch,
                  decoration: InputDecoration(
                    hintText: 'Search lab reports, doctors, summaries...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              store.setRecordSearch('');
                            },
                            icon: const Icon(Icons.close),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: RecordCategory.values
                      .map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(cat.label),
                            selected: store.selectedRecordFilter == cat,
                            onSelected: (_) => store.setRecordFilter(cat),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: records.isEmpty
                    ? const Center(
                        child: Text(
                          'No medical documents match this filter.',
                          style: TextStyle(color: CareVaultTheme.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: records.length,
                        itemBuilder: (context, index) {
                          final rec = records[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          rec.category.icon,
                                          color: CareVaultTheme.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            rec.title,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete record',
                                          onPressed: () => _confirmDelete(rec),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: CareVaultTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${rec.category.label} • ${rec.doctorOrLab}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: CareVaultTheme.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      rec.summary,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: CareVaultTheme.textSecondary,
                                      ),
                                    ),
                                    if (rec.photoName != null) ...[
                                      const SizedBox(height: 8),
                                      Chip(
                                        avatar: const Icon(
                                          Icons.attachment,
                                          size: 16,
                                        ),
                                        label: Text(
                                          '${rec.photoName} (${rec.photoSource ?? 'Attached'})',
                                        ),
                                      ),
                                    ],
                                  ],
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
