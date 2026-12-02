import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/carevault_models.dart';
import '../services/hardware_bridge.dart';
import '../state/carevault_scope.dart';

/// Custom viewfinder overlay screen for scanning prescriptions & lab reports.
class CameraScannerScreen extends StatefulWidget {
  const CameraScannerScreen({super.key});

  @override
  State<CameraScannerScreen> createState() => _CameraScannerScreenState();
}

class _CameraScannerScreenState extends State<CameraScannerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _doctorCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();

  RecordCategory _category = RecordCategory.prescription;
  PickedPhoto? _pickedPhoto;
  bool _showGrid = true;
  bool _flashOn = false;
  bool _capturing = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _doctorCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _captureOrPick({required bool fromCamera}) async {
    final store = CareVaultScope.of(context).store;
    setState(() => _capturing = true);
    final photo = await store.captureOrPickScan(fromCamera: fromCamera);
    if (!mounted) return;
    setState(() {
      _capturing = false;
      if (photo != null) _pickedPhoto = photo;
    });
  }

  Future<void> _saveRecord() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final store = CareVaultScope.of(context).store;
    await store.addMedicalRecord(
      title: _titleCtrl.text,
      category: _category,
      doctorOrLab: _doctorCtrl.text,
      summary: _summaryCtrl.text,
      attachment: _pickedPhoto,
    );
    if (!mounted) return;
    showCareVaultSnackBar(
      context,
      message: 'Medical record saved to Health Vault.',
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan & Digitize Medical Record'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 230,
              decoration: BoxDecoration(
                color: const Color(0xFF0B1F1E),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: CareVaultTheme.primary),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_pickedPhoto != null && _pickedPhoto!.bytes.length > 16)
                    Image.memory(_pickedPhoto!.bytes, fit: BoxFit.cover)
                  else
                    CustomPaint(
                      painter: _ScannerReticlePainter(showGrid: _showGrid),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.document_scanner_outlined,
                              size: 46,
                              color: Color(0xFF5EEAD4),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _pickedPhoto == null
                                  ? 'Align prescription or lab sheet inside corners'
                                  : 'Captured: ${_pickedPhoto!.fileName}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Toggle framing grid',
                          onPressed: () =>
                              setState(() => _showGrid = !_showGrid),
                          icon: Icon(
                            _showGrid ? Icons.grid_on : Icons.grid_off,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          tooltip: 'Toggle flash overlay',
                          onPressed: () =>
                              setState(() => _flashOn = !_flashOn),
                          icon: Icon(
                            _flashOn ? Icons.flash_on : Icons.flash_off,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _capturing
                        ? null
                        : () => _captureOrPick(fromCamera: true),
                    style: FilledButton.styleFrom(
                      backgroundColor: CareVaultTheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Capture Camera'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _capturing
                        ? null
                        : () => _captureOrPick(fromCamera: false),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Upload Gallery'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Record Metadata',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: CareVaultTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Document Title *',
                          hintText: 'e.g., Cardiology ECG Report',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter document title.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<RecordCategory>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: RecordCategory.selectable
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                  c.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _category = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _doctorCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Doctor / Lab Name',
                          hintText: 'e.g., Apollo Diagnostics',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _summaryCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Clinical Notes / Summary',
                          hintText: 'Key findings, follow-up instructions...',
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _saveRecord,
                        style: FilledButton.styleFrom(
                          backgroundColor: CareVaultTheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Save to Health Vault'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerReticlePainter extends CustomPainter {
  _ScannerReticlePainter({required this.showGrid});
  final bool showGrid;

  @override
  void paint(Canvas canvas, Size size) {
    if (showGrid) {
      final gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.14)
        ..strokeWidth = 1;
      for (var i = 1; i <= 2; i++) {
        final dx = size.width * (i / 3);
        final dy = size.height * (i / 3);
        canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
        canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
      }
    }

    final cornerPaint = Paint()
      ..color = const Color(0xFF2DD4BF)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const inset = 22.0;
    const arm = 26.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(inset, inset + arm)
        ..lineTo(inset, inset)
        ..lineTo(inset + arm, inset),
      cornerPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - inset - arm, inset)
        ..lineTo(size.width - inset, inset)
        ..lineTo(size.width - inset, inset + arm),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(inset, size.height - inset - arm)
        ..lineTo(inset, size.height - inset)
        ..lineTo(inset + arm, size.height - inset),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - inset - arm, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset - arm),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(_ScannerReticlePainter oldDelegate) =>
      oldDelegate.showGrid != showGrid;
}
