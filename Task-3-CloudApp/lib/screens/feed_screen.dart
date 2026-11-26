import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../controllers/app_scope.dart';
import '../models/api_models.dart';
import '../widgets/ui_helpers.dart';

/// Displays live JSON REST API data: INR Forex rates and Hacker News tech stories.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _inspectRawJson(TechNewsItem story) async {
    final pretty = const JsonEncoder.withIndent('  ').convert(story.rawJson);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('REST API JSON Payload'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: SelectableText(
                pretty,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: pretty));
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                if (!mounted) return;
                showCloudSnackBar(context, message: 'JSON payload copied.');
              },
              icon: const Icon(Icons.copy_outlined, size: 16),
              label: const Text('Copy JSON'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cloud = AppScope.cloudOf(context, listen: false);
    final auth = AppScope.authOf(context, listen: false);

    return ListenableBuilder(
      listenable: cloud,
      builder: (context, _) {
        final stories = cloud.filteredStories;
        final forex = cloud.forexRates;

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Live REST API Hub',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: CloudTheme.textPrimary,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Real-time JSON feeds + 1-tap Cloud Bookmarks.',
                          style: TextStyle(
                            fontSize: 13,
                            color: CloudTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CloudModeBadge(isLiveFirebase: auth.isLiveFirebase),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Refresh REST APIs',
                    onPressed: cloud.isLoadingFeed
                        ? null
                        : () => cloud.loadLiveFeed(force: true),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (forex != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [CloudTheme.primary, CloudTheme.primaryDark],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.currency_exchange,
                            size: 16,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Live INR Conversion (₹1,000 via REST API)',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: forex.rates.entries.map((entry) {
                            final converted = (entry.value * 1000)
                                .toStringAsFixed(entry.key == 'JPY' ? 0 : 2);
                            return Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${entry.key} $converted',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _searchController,
                onChanged: cloud.setFeedSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search live tech stories by title or domain...',
                  fillColor: CloudTheme.surface,
                  prefixIcon: const Icon(
                    Icons.search,
                    color: CloudTheme.textSecondary,
                  ),
                  suffixIcon: cloud.feedSearchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            cloud.setFeedSearchQuery('');
                          },
                          icon: const Icon(Icons.close),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: cloud.isLoadingFeed
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: CloudTheme.primary,
                        ),
                      )
                    : cloud.feedError != null
                        ? Center(
                            child: EmptyStateView(
                              icon: Icons.wifi_off_outlined,
                              title: 'Unable to reach REST API',
                              subtitle: cloud.feedError!,
                              actionLabel: 'Retry Request',
                              onAction: () => cloud.loadLiveFeed(force: true),
                            ),
                          )
                        : stories.isEmpty
                            ? EmptyStateView(
                                icon: Icons.newspaper_outlined,
                                title: 'No matching stories',
                                subtitle:
                                    'Try clearing your search or refreshing the REST feed.',
                                actionLabel: 'Reload Feed',
                                onAction: () {
                                  _searchController.clear();
                                  cloud.setFeedSearchQuery('');
                                  cloud.loadLiveFeed(force: true);
                                },
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.only(bottom: 96),
                                itemCount: stories.length,
                                itemBuilder: (context, index) {
                                  final story = stories[index];
                                  final bookmarked =
                                      cloud.isBookmarked(story.id);
                                  return _StoryCard(
                                    story: story,
                                    isBookmarked: bookmarked,
                                    onBookmark: () async {
                                      final msg =
                                          await cloud.toggleBookmark(story);
                                      if (!context.mounted || msg == null) {
                                        return;
                                      }
                                      showCloudSnackBar(context, message: msg);
                                    },
                                    onInspectJson: () =>
                                        _inspectRawJson(story),
                                    onCopyUrl: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: story.url),
                                      );
                                      if (!context.mounted) return;
                                      showCloudSnackBar(
                                        context,
                                        message: 'Article URL copied.',
                                      );
                                    },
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

class _StoryCard extends StatelessWidget {
  const _StoryCard({
    required this.story,
    required this.isBookmarked,
    required this.onBookmark,
    required this.onInspectJson,
    required this.onCopyUrl,
  });

  final TechNewsItem story;
  final bool isBookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onInspectJson;
  final VoidCallback onCopyUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CloudTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CloudTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: CloudTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.arrow_upward,
                      size: 14,
                      color: CloudTheme.primary,
                    ),
                    Text(
                      story.score.toString(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: CloudTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      story.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: CloudTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${story.domain} • by ${story.author} • ${story.commentsCount} comments',
                      style: const TextStyle(
                        fontSize: 12,
                        color: CloudTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isBookmarked ? 'Remove bookmark' : 'Save to Cloud',
                onPressed: onBookmark,
                icon: Icon(
                  isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: isBookmarked
                      ? CloudTheme.primary
                      : CloudTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              TextButton.icon(
                onPressed: onInspectJson,
                icon: const Icon(Icons.data_object, size: 15),
                label: const Text('JSON Payload'),
              ),
              TextButton.icon(
                onPressed: onCopyUrl,
                icon: const Icon(Icons.link, size: 15),
                label: const Text('Copy Link'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
