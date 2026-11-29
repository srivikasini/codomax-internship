import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../services/hardware_bridge.dart';
import '../state/quickbite_scope.dart';
import '../widgets/veg_badge.dart';

/// Camera viewfinder overlay screen supporting hardware camera capture and gallery upload.
class CameraOverlayScreen extends StatefulWidget {
  const CameraOverlayScreen({
    super.key,
    this.orderId,
  });

  final String? orderId;

  @override
  State<CameraOverlayScreen> createState() => _CameraOverlayScreenState();
}

class _CameraOverlayScreenState extends State<CameraOverlayScreen> {
  final TextEditingController _noteController = TextEditingController();
  bool _showGrid = true;
  bool _flashOn = false;
  bool _isPicking = false;
  PickedPhoto? _capturedPhoto;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _capture({required bool fromCamera}) async {
    if (_isPicking) return;
    setState(() {
      _isPicking = true;
    });

    final store = QuickBiteScope.of(context).store;
    final photo = await store.captureOrPickPhoto(fromCamera: fromCamera);
    if (!mounted) return;

    setState(() {
      _isPicking = false;
      if (photo != null) {
        _capturedPhoto = photo;
      }
    });

    if (photo == null) {
      showQuickBiteSnackBar(
        context,
        message: 'No image selected or camera cancelled.',
      );
    }
  }

  void _confirmAttachment() {
    final photo = _capturedPhoto;
    if (photo == null) return;

    if (widget.orderId != null) {
      QuickBiteScope.of(context).store.attachOrderReviewPhoto(
            orderId: widget.orderId!,
            photo: photo,
            note: _noteController.text,
          );
    }
    Navigator.of(context).pop(photo);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1120),
        foregroundColor: Colors.white,
        title: Text(
          widget.orderId != null
              ? 'Food Photo • ${widget.orderId}'
              : 'Camera Overlay',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle framing grid',
            onPressed: () {
              setState(() {
                _showGrid = !_showGrid;
              });
            },
            icon: Icon(_showGrid ? Icons.grid_on : Icons.grid_off),
          ),
          IconButton(
            tooltip: 'Toggle flash indicator',
            onPressed: () {
              setState(() {
                _flashOn = !_flashOn;
              });
            },
            icon: Icon(_flashOn ? Icons.flash_on : Icons.flash_off),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_capturedPhoto != null)
                          Image.memory(
                            _capturedPhoto!.bytes,
                            fit: BoxFit.cover,
                          )
                        else
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF1E293B),
                                  Color(0xFF0F172A),
                                ],
                              ),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.camera_alt_outlined,
                                  size: 56,
                                  color: Colors.white54,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Align dish or package inside frame',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Tap Capture or choose from Device Gallery',
                                  style: TextStyle(
                                    color: Colors.white38,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _CameraReticlePainter(showGrid: _showGrid),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _capturedPhoto != null
                                  ? '${_capturedPhoto!.sourceLabel} • ${_capturedPhoto!.fileName}'
                                  : (_flashOn ? 'FLASH: ON' : 'OVERLAY READY'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isPicking
                            ? null
                            : () => _capture(fromCamera: false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white30),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isPicking
                            ? null
                            : () => _capture(fromCamera: true),
                        style: FilledButton.styleFrom(
                          backgroundColor: QuickBiteTheme.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Capture Camera'),
                      ),
                    ),
                  ],
                ),
                if (_capturedPhoto != null) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _noteController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      hintText: 'Add a quick delivery/food review note...',
                      hintStyle: const TextStyle(color: Colors.white54),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _confirmAttachment,
                      style: FilledButton.styleFrom(
                        backgroundColor: QuickBiteTheme.vegGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Attach Photo to Order'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CameraReticlePainter extends CustomPainter {
  const _CameraReticlePainter({required this.showGrid});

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
      ..color = QuickBiteTheme.accent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const inset = 22.0;
    const arm = 26.0;

    // Top-left
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset + arm, inset),
      cornerPaint,
    );
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset, inset + arm),
      cornerPaint,
    );
    // Top-right
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(size.width - inset - arm, inset),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(size.width - inset, inset + arm),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(inset + arm, size.height - inset),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(inset, size.height - inset - arm),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(size.width - inset, size.height - inset),
      Offset(size.width - inset - arm, size.height - inset),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width - inset, size.height - inset),
      Offset(size.width - inset, size.height - inset - arm),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CameraReticlePainter oldDelegate) {
    return oldDelegate.showGrid != showGrid;
  }
}
