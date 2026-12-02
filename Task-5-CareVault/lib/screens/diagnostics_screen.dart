import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../state/carevault_scope.dart';

/// Engineering console displaying Hardware Permissions, Frame Profiler, Errors & Logs.
class DiagnosticsScreen extends StatelessWidget {
  const DiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = CareVaultScope.of(context);
    final store = scope.store;
    final profiler = scope.profiler;
    final telemetry = scope.telemetry;

    return Scaffold(
      appBar: AppBar(title: const Text('System Diagnostics & Profiling')),
      body: ListenableBuilder(
        listenable: Listenable.merge([store, profiler, telemetry]),
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Architecture & Build Configuration',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _InfoRow('Environment Flavor', store.config.flavorLabel),
                      _InfoRow(
                        'Cloud Auth Backend',
                        store.cloudRepository.backendLabel,
                      ),
                      _InfoRow(
                        'Local Database Records',
                        '${store.medications.length} Meds • ${store.vitals.length} Vitals • ${store.records.length} Docs',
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
                        'Device Hardware & Permissions',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _InfoRow('GPS Location', store.locationPermission.label),
                      _InfoRow('Camera Scanner', store.cameraPermission.label),
                      _InfoRow('Gallery Upload', store.galleryPermission.label),
                      _InfoRow(
                        'Notifications',
                        store.notificationPermission.label,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: store.detectLiveGps,
                            icon: const Icon(Icons.my_location, size: 17),
                            label: const Text('Probe GPS'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: store.requestNotificationAccess,
                            icon: const Icon(
                              Icons.notifications_active_outlined,
                              size: 17,
                            ),
                            label: const Text('Enable Alerts'),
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
                        'Live Frame Timing Profiler',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _InfoRow(
                        'Estimated FPS',
                        '${profiler.estimatedFps.toStringAsFixed(1)} fps',
                      ),
                      _InfoRow(
                        'Build / Raster Time',
                        '${profiler.lastBuildMs.toStringAsFixed(2)} ms / ${profiler.lastRasterMs.toStringAsFixed(2)} ms',
                      ),
                      _InfoRow(
                        'Sampled / Slow Frames',
                        '${profiler.sampledFrames} / ${profiler.slowFrames}',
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Global Error Boundary (${telemetry.errorCount})',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: telemetry.triggerSimulatedError,
                            child: const Text('Simulate Error'),
                          ),
                        ],
                      ),
                      if (telemetry.events.isEmpty)
                        const Text(
                          'Zero runtime exceptions captured.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: CareVaultTheme.textSecondary,
                          ),
                        )
                      else
                        ...telemetry.events.take(5).map(
                              (e) => Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '[${e.source}] ${e.message}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: CareVaultTheme.danger,
                                  ),
                                ),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'State & Sync Action Log (${store.actionLogs.length})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (store.actionLogs.isEmpty)
                        const Text(
                          'Interact with Meds, Vitals, or Records to observe action traces.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: CareVaultTheme.textSecondary,
                          ),
                        )
                      else
                        ...store.actionLogs.take(10).map(
                              (log) => Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: Text(
                                  '${log.action} • ${log.detail}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: CareVaultTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: CareVaultTheme.textSecondary,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: CareVaultTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
