import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../state/quickbite_scope.dart';
import '../widgets/veg_badge.dart';
import 'camera_overlay_screen.dart';

/// Displays hardware permissions, live frame profiler metrics, error logs, and state actions.
class DiagnosticsScreen extends StatelessWidget {
  const DiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = QuickBiteScope.of(context);
    final store = scope.store;
    final profiler = scope.profiler;
    final telemetry = scope.errorTelemetry;

    return ListenableBuilder(
      listenable: Listenable.merge([store, profiler, telemetry]),
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hardware & Profiling',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: QuickBiteTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Device permissions, live frame timings, error boundary logs, and build flavor config.',
                style: TextStyle(
                  fontSize: 13,
                  color: QuickBiteTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Build Configuration (--dart-define=APP_ENV)',
                child: Column(
                  children: [
                    _KvRow('Active Flavor', store.config.environment.label),
                    _KvRow('App Title', store.config.appName),
                    _KvRow('API Base URL', store.config.apiBaseUrl),
                    _KvRow(
                      'Delivery / GST',
                      '₹${store.config.deliveryFeeInr.round()} / ${(store.config.gstRate * 100).round()}%',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Device Hardware & Permissions',
                child: Column(
                  children: [
                    _KvRow(
                      'Location (GPS)',
                      '${store.locationPermission.label} • ${store.selectedLocation.formattedCoords}',
                    ),
                    _KvRow('Camera Capture', store.cameraPermission.label),
                    _KvRow('Photo Gallery', store.galleryPermission.label),
                    _KvRow(
                      'Notifications',
                      store.notificationPermission.label,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            final err = await store.detectLiveGpsLocation();
                            if (!context.mounted) return;
                            showQuickBiteSnackBar(
                              context,
                              message: err ??
                                  'GPS fix: ${store.selectedLocation.formattedCoords}',
                              isError: err != null,
                            );
                          },
                          icon: const Icon(Icons.my_location, size: 17),
                          label: const Text('Fetch GPS'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const CameraOverlayScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.camera_alt_outlined, size: 17),
                          label: const Text('Camera Overlay'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            final status = await store.requestNotifications();
                            if (!context.mounted) return;
                            showQuickBiteSnackBar(
                              context,
                              message: 'Notifications: ${status.label}',
                            );
                          },
                          icon: const Icon(
                            Icons.notifications_active_outlined,
                            size: 17,
                          ),
                          label: const Text('Allow Alerts'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Live Frame Profiler (SchedulerBinding)',
                trailing: TextButton(
                  onPressed: profiler.resetMetrics,
                  child: const Text('Reset'),
                ),
                child: Column(
                  children: [
                    _KvRow(
                      'Estimated FPS',
                      '${profiler.estimatedFps.toStringAsFixed(1)} fps',
                    ),
                    _KvRow(
                      'Avg Build / Raster',
                      '${profiler.averageBuildMs.toStringAsFixed(2)} ms / ${profiler.averageRasterMs.toStringAsFixed(2)} ms',
                    ),
                    _KvRow(
                      'Frames / Slow (>16.6ms)',
                      '${profiler.totalFrames} total / ${profiler.jankyFrames} slow',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Global Error Boundary (${telemetry.errorCount})',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: store.triggerTestError,
                      child: const Text('Simulate Error'),
                    ),
                    if (telemetry.errorCount > 0)
                      TextButton(
                        onPressed: telemetry.clearLogs,
                        child: const Text('Clear'),
                      ),
                  ],
                ),
                child: telemetry.logs.isEmpty
                    ? const Text(
                        'No uncaught framework or hardware errors captured.',
                        style: TextStyle(
                          fontSize: 13,
                          color: QuickBiteTheme.textSecondary,
                        ),
                      )
                    : Column(
                        children: telemetry.logs.take(5).map((log) {
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: QuickBiteTheme.danger
                                  .withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  log.source,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: QuickBiteTheme.danger,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  log.message,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'State Action Log (${store.actionLogs.length})',
                child: store.actionLogs.isEmpty
                    ? const Text(
                        'Actions dispatched through QuickBiteStore appear here.',
                        style: TextStyle(
                          fontSize: 13,
                          color: QuickBiteTheme.textSecondary,
                        ),
                      )
                    : Column(
                        children: store.actionLogs.take(8).map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: QuickBiteTheme.primary
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    entry.action,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: QuickBiteTheme.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    entry.detail,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: QuickBiteTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: QuickBiteTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: QuickBiteTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: QuickBiteTheme.textPrimary,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _KvRow extends StatelessWidget {
  const _KvRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            '$label:',
            style: const TextStyle(
              fontSize: 13,
              color: QuickBiteTheme.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: QuickBiteTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
