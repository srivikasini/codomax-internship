import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../controllers/app_scope.dart';
import '../controllers/cloud_controller.dart';
import '../models/cloud_models.dart';
import '../widgets/ui_helpers.dart';

/// Form screen for creating or editing a [CloudNote] synced to cloud storage.
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.existingNote,
  });

  final CloudNote? existingNote;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  late CloudNoteTag _tag;
  late bool _isPinned;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final note = widget.existingNote;
    _titleController = TextEditingController(text: note?.title ?? '');
    _contentController = TextEditingController(text: note?.content ?? '');
    _tag = note?.tag ?? CloudNoteTag.tech;
    _isPinned = note?.isPinned ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
    });

    final cloud = AppScope.cloudOf(context, listen: false);
    final error = await cloud.saveNote(
      existingId: widget.existingNote?.id,
      title: _titleController.text,
      content: _contentController.text,
      tag: _tag,
      isPinned: _isPinned,
      createdAt: widget.existingNote?.createdAt,
    );

    if (!mounted) return;
    setState(() {
      _isSaving = false;
    });

    if (error != null) {
      showCloudSnackBar(context, message: error, isError: true);
      return;
    }

    showCloudSnackBar(
      context,
      message: widget.existingNote != null
          ? 'Cloud note updated.'
          : 'Cloud note saved.',
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cloud = AppScope.cloudOf(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingNote != null ? 'Edit Note' : 'New Cloud Note'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: CloudTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: CloudTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      maxLength: CloudController.maxNoteTitleLength,
                      decoration: const InputDecoration(
                        labelText: 'Title *',
                        hintText: 'e.g., Firebase security checklist',
                      ),
                      validator: cloud.validateNoteTitle,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _contentController,
                      maxLength: CloudController.maxNoteContentLength,
                      maxLines: 6,
                      minLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Content',
                        hintText: 'Write your cloud-synced note...',
                        alignLabelWithHint: true,
                      ),
                      validator: cloud.validateNoteContent,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Tag',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: CloudTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CloudNoteTag.values.map((tag) {
                        final selected = _tag == tag;
                        return ChoiceChip(
                          label: Text(tag.label),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: tag.color,
                          backgroundColor: CloudTheme.background,
                          side: BorderSide(
                            color: selected ? tag.color : CloudTheme.border,
                          ),
                          labelStyle: TextStyle(
                            color: selected
                                ? Colors.white
                                : CloudTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _tag = tag;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Material(
                      color: CloudTheme.background,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: CloudTheme.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SwitchListTile(
                        value: _isPinned,
                        activeThumbColor: CloudTheme.primary,
                        title: const Text(
                          'Pin note to top',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CloudTheme.textPrimary,
                          ),
                        ),
                        onChanged: (val) {
                          setState(() {
                            _isPinned = val;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isSaving
                                ? null
                                : () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: _isSaving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: CloudTheme.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                            ),
                            icon: const Icon(Icons.cloud_upload_outlined),
                            label: Text(
                              widget.existingNote != null
                                  ? 'Update Note'
                                  : 'Save to Cloud',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
