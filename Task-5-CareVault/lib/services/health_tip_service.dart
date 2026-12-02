import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/carevault_models.dart';

/// Fetches daily wellness advisories via HTTP REST API with offline fallback.
class HealthTipService {
  HealthTipService({http.Client? client, String? endpointUrl})
      : _client = client ?? http.Client(),
        _endpointUrl = endpointUrl ?? 'https://api.adviceslip.com/advice';

  final http.Client _client;
  final String _endpointUrl;

  Future<HealthAdvisory> fetchDailyAdvisory({int fallbackIndex = 0}) async {
    try {
      final response = await _client
          .get(Uri.parse(_endpointUrl))
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final slip = decoded['slip'] as Map<String, dynamic>?;
        final text = (slip?['advice'] as String?)?.trim();
        final slipId = (slip?['id'] as num?)?.toInt() ?? 101;
        if (text != null && text.isNotEmpty) {
          return HealthAdvisory(
            id: slipId,
            advice: text,
            sourceLabel: 'Live REST API • adviceslip.com',
            isLiveApi: true,
            rawJson: const JsonEncoder.withIndent('  ').convert(decoded),
            fetchedAt: DateTime.now(),
          );
        }
      }
    } catch (_) {
      // Fallback gracefully when offline or rate-limited.
    }

    const tips = [
      'Stay hydrated with 2.5L of water daily and keep consistent medication timing.',
      'Take a 2-minute posture & eye break every 45 minutes of screen time.',
      'Record morning resting blood pressure before caffeine for reliable baselines.',
      'Keep emergency contacts and allergy notes updated in your offline Health Vault.',
    ];
    final chosen = tips[fallbackIndex % tips.length];
    final payload = {
      'source': 'offline_clinical_cache',
      'advisory_id': fallbackIndex + 1,
      'advice': chosen,
    };
    return HealthAdvisory(
      id: fallbackIndex + 1,
      advice: chosen,
      sourceLabel: 'Offline Clinical Cache',
      isLiveApi: false,
      rawJson: const JsonEncoder.withIndent('  ').convert(payload),
      fetchedAt: DateTime.now(),
    );
  }
}
