import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/api_models.dart';

/// Exception raised when a REST API call fails or returns unexpected JSON.
class RestApiException implements Exception {
  const RestApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      statusCode != null ? 'HTTP $statusCode: $message' : message;
}

/// Consumes live JSON REST APIs using `package:http` with timeout and payload validation.
class RestApiService {
  RestApiService({http.Client? client}) : _client = client ?? http.Client();

  static const String _hnBaseUrl = 'https://hacker-news.firebaseio.com/v0';
  static const String _forexUrl = 'https://open.er-api.com/v6/latest/INR';
  static const Duration _timeout = Duration(seconds: 12);

  final http.Client _client;

  /// Fetches the top [limit] stories from the Hacker News JSON REST API.
  Future<List<TechNewsItem>> fetchTopTechStories({int limit = 12}) async {
    final idsUri = Uri.parse('$_hnBaseUrl/topstories.json');
    final idsJson = await _getJson(idsUri);
    if (idsJson is! List) {
      throw const RestApiException('Expected a JSON array of story IDs.');
    }

    final topIds = idsJson
        .whereType<num>()
        .take(limit)
        .map((n) => n.toInt())
        .toList(growable: false);

    final futures = topIds.map((id) async {
      try {
        final itemJson = await _getJson(Uri.parse('$_hnBaseUrl/item/$id.json'));
        if (itemJson is Map<String, dynamic>) {
          return TechNewsItem.fromJson(itemJson);
        }
        if (itemJson is Map) {
          return TechNewsItem.fromJson(Map<String, dynamic>.from(itemJson));
        }
      } catch (_) {
        return null;
      }
      return null;
    });

    final resolved = await Future.wait(futures);
    final stories = resolved.whereType<TechNewsItem>().toList(growable: false);
    if (stories.isEmpty) {
      throw const RestApiException('No readable stories returned by REST API.');
    }
    return stories;
  }

  /// Fetches live INR exchange rates from the ExchangeRate JSON REST API.
  Future<ForexRatesSnapshot> fetchInrForexRates() async {
    final decoded = await _getJson(Uri.parse(_forexUrl));
    if (decoded is! Map) {
      throw const RestApiException('Expected a JSON object for exchange rates.');
    }
    try {
      return ForexRatesSnapshot.fromJson(Map<String, dynamic>.from(decoded));
    } on FormatException catch (e) {
      throw RestApiException(e.message);
    }
  }

  Future<dynamic> _getJson(Uri uri) async {
    try {
      final response = await _client.get(
        uri,
        headers: const {'Accept': 'application/json'},
      ).timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw RestApiException(
          'Server returned an error response.',
          statusCode: response.statusCode,
        );
      }

      return jsonDecode(response.body);
    } on TimeoutException {
      throw const RestApiException(
        'Request timed out. Check your internet connection and retry.',
      );
    } on FormatException {
      throw const RestApiException('Failed to parse JSON payload from server.');
    } on RestApiException {
      rethrow;
    } catch (e) {
      throw RestApiException('Network request failed: $e');
    }
  }
}
