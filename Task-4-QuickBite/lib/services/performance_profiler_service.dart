import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Tracks live UI frame timings (`build` & `raster` ms) and slow-frame count.
class PerformanceProfilerService extends ChangeNotifier {
  static const int _windowSize = 40;
  static const double _budgetMs = 16.67;

  final List<double> _buildMsSamples = [];
  final List<double> _rasterMsSamples = [];
  int _totalFrames = 0;
  int _jankyFrames = 0;
  bool _isAttached = false;

  int get totalFrames => _totalFrames;
  int get jankyFrames => _jankyFrames;

  double get averageBuildMs => _average(_buildMsSamples);
  double get averageRasterMs => _average(_rasterMsSamples);
  double get averageTotalMs => averageBuildMs + averageRasterMs;

  double get estimatedFps {
    final total = averageTotalMs;
    if (total <= 0) return 60.0;
    return (1000.0 / total).clamp(1.0, 60.0);
  }

  void attach() {
    if (_isAttached) return;
    _isAttached = true;
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  void _onFrameTimings(List<FrameTiming> timings) {
    if (timings.isEmpty) return;

    for (final timing in timings) {
      final buildMs = timing.buildDuration.inMicroseconds / 1000.0;
      final rasterMs = timing.rasterDuration.inMicroseconds / 1000.0;

      _totalFrames++;
      if ((buildMs + rasterMs) > _budgetMs) {
        _jankyFrames++;
      }

      _buildMsSamples.add(buildMs);
      _rasterMsSamples.add(rasterMs);
      if (_buildMsSamples.length > _windowSize) {
        _buildMsSamples.removeAt(0);
      }
      if (_rasterMsSamples.length > _windowSize) {
        _rasterMsSamples.removeAt(0);
      }
    }

    notifyListeners();
  }

  void resetMetrics() {
    _buildMsSamples.clear();
    _rasterMsSamples.clear();
    _totalFrames = 0;
    _jankyFrames = 0;
    notifyListeners();
  }

  double _average(List<double> samples) {
    if (samples.isEmpty) return 0.0;
    final sum = samples.fold<double>(0.0, (a, b) => a + b);
    return sum / samples.length;
  }

  @override
  void dispose() {
    if (_isAttached) {
      SchedulerBinding.instance.removeTimingsCallback(_onFrameTimings);
      _isAttached = false;
    }
    super.dispose();
  }
}
