import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Captures live frame build/raster durations from SchedulerBinding.
class PerformanceProfilerService extends ChangeNotifier {
  double _lastBuildMs = 4.2;
  double _lastRasterMs = 3.8;
  int _sampledFrames = 0;
  int _slowFrames = 0;
  bool _attached = false;

  double get lastBuildMs => _lastBuildMs;
  double get lastRasterMs => _lastRasterMs;
  int get sampledFrames => _sampledFrames;
  int get slowFrames => _slowFrames;

  double get estimatedFps {
    final total = _lastBuildMs + _lastRasterMs;
    if (total <= 16.6) return 60.0;
    return (1000.0 / total).clamp(15.0, 60.0);
  }

  void attach() {
    if (_attached) return;
    _attached = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void _onTimings(List<FrameTiming> timings) {
    if (timings.isEmpty) return;
    final latest = timings.last;
    _lastBuildMs = latest.buildDuration.inMicroseconds / 1000.0;
    _lastRasterMs = latest.rasterDuration.inMicroseconds / 1000.0;
    _sampledFrames += timings.length;
    for (final t in timings) {
      if ((t.buildDuration + t.rasterDuration).inMilliseconds > 16) {
        _slowFrames++;
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    if (_attached) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
      _attached = false;
    }
    super.dispose();
  }
}
