import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../controllers/app_scope.dart';
import '../models/cloud_models.dart';
import '../widgets/ui_helpers.dart';

/// Displays saved REST API articles stored under `users/{uid}/bookmarks`.
class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  Future<void> _remove(BuildContext context, SavedArticle item) async {
    final confirmed = await showCloudConfirmDialog(
      context,
      title: 'Remove Bookmark',
      message: 'Remove "${item.title}" from Cloud Bookmarks?',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !context.mounted) return;

    final err = await AppScope.cloudOf(context, listen: false)
        .removeBookmark(item.id);
    if (!context.mounted) return;
    showCloudSnackBar(
      context,
      message: err ?? 'Bookmark removed.',
      isError: err != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cloud = AppScope.cloudOf(context, listen: false);

    return ListenableBuilder(
      listenable: cloud,
      builder: (context, _) {
        final items = cloud.bookmarks;

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cloud Bookmarks',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: CloudTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Articles saved from the Live REST API feed.',
                style: TextStyle(
                  fontSize: 13,
                  color: CloudTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: items.isEmpty
                    ? const SingleChildScrollView(
                        child: EmptyStateView(
                          icon: Icons.bookmarks_outlined,
                          title: 'No bookmarks saved yet',
                          subtitle:
                              'Tap the bookmark icon on any story in the Live API tab to save it to your cloud collection.',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 96),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: CloudTheme.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: CloudTheme.border),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.bookmark,
                                  color: CloudTheme.primary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: CloudTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.url,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: CloudTheme.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'by ${item.author} • ${item.score} pts',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: CloudTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Copy URL',
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: item.url),
                                    );
                                    if (!context.mounted) return;
                                    showCloudSnackBar(
                                      context,
                                      message: 'Article link copied.',
                                    );
                                  },
                                  icon: const Icon(Icons.copy_outlined, size: 19),
                                ),
                                IconButton(
                                  tooltip: 'Remove',
                                  onPressed: () => _remove(context, item),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 19,
                                    color: CloudTheme.danger,
                                  ),
                                ),
                              ],
                            ),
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
