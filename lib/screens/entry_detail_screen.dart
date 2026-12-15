import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/mood_entry.dart';
import '../state/mood_entries_notifier.dart';
import '../widgets/mood_card.dart';
import '../widgets/mood_entry_form.dart';
import '../widgets/mood_score_indicator.dart';
import 'not_found_screen.dart';

/// One entry, found by the ID in the address, for example /entries/sample-4.
///
/// The note can be edited here. Whether the editor is open and the text being
/// typed are local to this screen; the entry itself lives in the shared
/// moodEntriesProvider.
class EntryDetailScreen extends ConsumerStatefulWidget {
  const EntryDetailScreen({super.key, required this.entryId});

  /// The ID from the address. It may belong to no entry at all.
  final String entryId;

  @override
  ConsumerState<EntryDetailScreen> createState() => _EntryDetailScreenState();
}

class _EntryDetailScreenState extends ConsumerState<EntryDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  bool _editing = false; // only this screen needs it

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _startEditing(MoodEntry entry) {
    _noteController.text = entry.note ?? '';
    setState(() => _editing = true);
  }

  void _saveNote() {
    // Over the limit: the error shows and nothing changes.
    if (!_formKey.currentState!.validate()) return;
    final note = _noteController.text.trim();
    // read, not watch: this is a callback
    ref
        .read(moodEntriesProvider.notifier)
        .updateNote(widget.entryId, note.isEmpty ? null : note);
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    // Look the entry up in the shared list on every build. A copy of the
    // entry handed over by the history would go stale after a change.
    final entry = findEntry(ref.watch(moodEntriesProvider), widget.entryId);
    if (entry == null) return const NotFoundScreen();

    final theme = Theme.of(context);
    final note = entry.note;

    return Scaffold(
      appBar: AppBar(title: const Text('Entry')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    MoodScoreIndicator(score: entry.score, size: 56),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        formatEntryTime(entry.createdAt),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Note', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Text(
                  note ?? 'No note',
                  style: note == null
                      ? theme.textTheme.bodyLarge?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: theme.colorScheme.onSurfaceVariant,
                        )
                      : theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                if (_editing)
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            labelText: 'Note (optional)',
                            border: OutlineInputBorder(),
                          ),
                          minLines: 1,
                          maxLines: 3,
                          maxLength: maxNoteLength,
                          maxLengthEnforcement: MaxLengthEnforcement.none,
                          validator: validateNote, // the Lab 4 rule
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  setState(() => _editing = false),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: _saveNote,
                              child: const Text('Save note'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () => _startEditing(entry),
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit note'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
