/// Parsed tech story item returned by the Hacker News REST API.
class TechNewsItem {
  const TechNewsItem({
    required this.id,
    required this.title,
    required this.url,
    required this.author,
    required this.score,
    required this.commentsCount,
    required this.publishedAt,
    required this.rawJson,
  });

  final int id;
  final String title;
  final String url;
  final String author;
  final int score;
  final int commentsCount;
  final DateTime publishedAt;
  final Map<String, dynamic> rawJson;

  String get domain {
    final parsed = Uri.tryParse(url);
    if (parsed == null || parsed.host.isEmpty) return 'news.ycombinator.com';
    return parsed.host.replaceFirst('www.', '');
  }

  factory TechNewsItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'] is num ? (json['id'] as num).toInt() : 0;
    final rawTitle = json['title'];
    final title = rawTitle is String && rawTitle.trim().isNotEmpty
        ? rawTitle.trim()
        : 'Untitled Story';

    final rawUrl = json['url'];
    final url = rawUrl is String && rawUrl.trim().isNotEmpty
        ? rawUrl.trim()
        : 'https://news.ycombinator.com/item?id=$id';

    final rawBy = json['by'];
    final author = rawBy is String && rawBy.trim().isNotEmpty
        ? rawBy.trim()
        : 'community';

    final score = json['score'] is num ? (json['score'] as num).toInt() : 0;
    final descendants =
        json['descendants'] is num ? (json['descendants'] as num).toInt() : 0;
    final unixTime =
        json['time'] is num ? (json['time'] as num).toInt() : 0;

    return TechNewsItem(
      id: id,
      title: title,
      url: url,
      author: author,
      score: score,
      commentsCount: descendants,
      publishedAt: unixTime > 0
          ? DateTime.fromMillisecondsSinceEpoch(unixTime * 1000)
          : DateTime.now(),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Parsed live INR currency exchange rates snapshot from ExchangeRate REST API.
class ForexRatesSnapshot {
  const ForexRatesSnapshot({
    required this.baseCode,
    required this.updatedLabel,
    required this.rates,
  });

  final String baseCode;
  final String updatedLabel;
  final Map<String, double> rates;

  static const List<String> featuredCurrencies = [
    'USD',
    'EUR',
    'GBP',
    'AED',
    'SGD',
    'JPY',
  ];

  factory ForexRatesSnapshot.fromJson(Map<String, dynamic> json) {
    final base = (json['base_code'] as String?)?.trim() ?? 'INR';
    final updated =
        (json['time_last_update_utc'] as String?)?.trim() ?? 'Live';
    final rawRates = json['rates'];
    if (rawRates is! Map) {
      throw const FormatException('Missing rates object in REST API payload.');
    }

    final parsed = <String, double>{};
    for (final code in featuredCurrencies) {
      final value = rawRates[code];
      if (value is num) {
        parsed[code] = value.toDouble();
      }
    }

    return ForexRatesSnapshot(
      baseCode: base,
      updatedLabel: updated,
      rates: Map<String, double>.unmodifiable(parsed),
    );
  }
}
