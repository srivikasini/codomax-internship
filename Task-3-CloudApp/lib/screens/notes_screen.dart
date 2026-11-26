import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../controllers/app_scope.dart';
import '../models/cloud_models.dart';
import '../widgets/ui_helpers.dart';
import 'note_editor_screen.dart';

/// Displays user-scoped cloud notes with search, tag filters, pinning, and CRUD.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor({CloudNote? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(existingNote: existing),
      ),
    );
  }

  Future<void> _deleteNote(CloudNote note) async {
    final confirmed = await showCloudConfirmDialog(
      context,
      title: 'Delete Cloud Note',
      message: 'Remove "${note.title}" from your cloud storage?',
    );
    if (!confirmed || !mounted) return;

    final error =
        await AppScope.cloudOf(context, listen: false).deleteNote(note.id);
    if (!mounted) return;
    showCloudSnackBar(
      context,
      message: error ?? 'Note deleted.',
      isError: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cloud = AppScope.cloudOf(context, listen: false);

    return ListenableBuilder(
      listenable: cloud,
      builder: (context, _) {
        final notes = cloud.filteredNotes;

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
                          'Cloud Notes',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: CloudTheme.textPrimary,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'User-scoped collection synced by UID.',
                          style: TextStyle(
                            fontSize: 13,
                            color: CloudTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openEditor(),
                    style: FilledButton.styleFrom(
                      backgroundColor: CloudTheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New Note'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                onChanged: cloud.setNotesSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search your cloud notes...',
                  fillColor: CloudTheme.surface,
                  prefixIcon: const Icon(
                    Icons.search,
                    color: CloudTheme.textSecondary,
                  ),
                  suffixIcon: cloud.notesSearchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            cloud.setNotesSearchQuery('');
                          },
                          icon: const Icon(Icons.close),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: cloud.selectedTagFilter == null,
                        showCheckmark: false,
                        selectedColor: CloudTheme.primary,
                        backgroundColor: CloudTheme.surface,
                        labelStyle: TextStyle(
                          color: cloud.selectedTagFilter == null
                              ? Colors.white
                              : CloudTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => cloud.setTagFilter(null),
                      ),
                    ),
                    ...CloudNoteTag.values.map((tag) {
                      final selected = cloud.selectedTagFilter == tag;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(tag.label),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: tag.color,
                          backgroundColor: CloudTheme.surface,
                          labelStyle: TextStyle(
                            color: selected
                                ? Colors.white
                                : CloudTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => cloud.setTagFilter(tag),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: cloud.isLoadingCloud
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: CloudTheme.primary,
                        ),
                      )
                    : notes.isEmpty
                        ? SingleChildScrollView(
                            padding: const EdgeInsets.only(bottom: 96),
                            child: EmptyStateView(
                              icon: Icons.note_alt_outlined,
                              title: cloud.notes.isEmpty
                                  ? 'No cloud notes yet'
                                  : 'No matching notes',
                              subtitle: cloud.notes.isEmpty
                                  ? 'Create your first note stored under users/{uid}/notes.'
                                  : 'Try clearing your search or tag filter.',
                              actionLabel: cloud.notes.isEmpty
                                  ? 'Create First Note'
                                  : 'Clear Filters',
                              onAction: () {
                                if (cloud.notes.isEmpty) {
                                  _openEditor();
                                } else {
                                  _searchController.clear();
                                  cloud.setNotesSearchQuery('');
                                  cloud.setTagFilter(null);
                                }
                              },
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.only(bottom: 96),
                            itemCount: notes.length,
                            itemBuilder: (context, index) {
                              final note = notes[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: CloudTheme.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: note.isPinned
                                        ? CloudTheme.primary
                                            .withValues(alpha: 0.4)
                                        : CloudTheme.border,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: note.tag.color
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            note.tag.label,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: note.tag.color,
                                            ),
                                          ),
                                        ),
                                        if (note.isPinned) ...[
                                          const SizedBox(width: 8),
                                          const Icon(
                                            Icons.push_pin,
                                            size: 15,
                                            color: CloudTheme.primary,
                                          ),
                                        ],
                                        const Spacer(),
                                        IconButton(
                                          tooltip: note.isPinned
                                              ? 'Unpin'
                                              : 'Pin note',
                                          onPressed: () =>
                                              cloud.togglePin(note),
                                          icon: Icon(
                                            note.isPinned
                                                ? Icons.push_pin
                                                : Icons.push_pin_outlined,
                                            size: 19,
                                            color: CloudTheme.primary,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Edit',
                                          onPressed: () =>
                                              _openEditor(existing: note),
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 19,
                                            color: CloudTheme.textSecondary,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete',
                                          onPressed: () => _deleteNote(note),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 19,
                                            color: CloudTheme.danger,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      note.title,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: CloudTheme.textPrimary,
                                      ),
                                    ),
                                    if (note.content.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        note.content,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          height: 1.4,
                                          color: CloudTheme.textSecondary,
                                        ),
                                      ),
                                    ],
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
