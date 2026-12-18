import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/note_item.dart';
import '../providers/settings_provider.dart';
import '../storage/local_store.dart';

/// LW11: Offline-First Notes & Settings Vault (single responsive screen).
/// Everything here survives a force-quit: theme, username, notes.
class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  late final LocalStore _store;
  late List<NoteItem> _notes;
  final _nameController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _store = context.read<LocalStore>();
    _notes = _store.loadNotes(); // restore notes from disk
    _nameController.text = _store.savedDisplayName ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _snack(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(text),
        action: action,
      ));
  }

  String _nowText() {
    final d = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year}  ${two(d.hour)}:${two(d.minute)}';
  }

  // ---------------- username (String) ----------------
  Future<void> _saveName() async {
    final settings = context.read<SettingsProvider>();
    await settings.setDisplayName(_nameController.text);
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    _snack('Saved "${settings.displayName}" on this device');
  }

  // ---------------- notes (List<NoteItem> -> JSON) ----------------
  /// Every change = encode the whole list to JSON and write it to disk.
  Future<void> _persist() async {
    await _store.saveNotes(_notes);
    if (mounted) setState(() {}); // refresh the "raw JSON" panel
  }

  void _addNote() {
    final title = _noteController.text.trim();
    if (title.isEmpty) return;
    setState(() {
      _notes.insert(
        0, // newest note goes to the top
        NoteItem(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title,
          dateText: _nowText(),
        ),
      );
    });
    _noteController.clear();
    _persist();
  }

  void _toggle(int index, bool? value) {
    setState(() {
      _notes[index] = _notes[index].copyWith(isCompleted: value ?? false);
    });
    _persist();
  }

  void _delete(int index) {
    final removed = _notes[index];
    setState(() => _notes.removeAt(index));
    _persist();
    _snack(
      'Note deleted',
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () {
          if (!mounted) return;
          setState(() => _notes.insert(index.clamp(0, _notes.length), removed));
          _persist();
        },
      ),
    );
  }

  Future<void> _resetVault() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset vault?'),
        content: const Text(
            'Deletes the saved theme, username and all notes from this device.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Reset')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _store.clearAll();
    if (!mounted) return;
    context.read<SettingsProvider>().reloadFromStore();
    setState(() {
      _notes = [];
      _nameController.clear();
    });
    _snack('Vault cleared');
  }

  // ---------------- UI ----------------
  Widget _section(String title, IconData icon, List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _noteTile(int i) {
    final n = _notes[i];
    return ListTile(
      key: ValueKey(n.id),
      contentPadding: EdgeInsets.zero,
      leading: Checkbox(
        value: n.isCompleted,
        onChanged: (v) => _toggle(i, v),
      ),
      title: Text(
        n.title,
        style: TextStyle(
          decoration: n.isCompleted ? TextDecoration.lineThrough : null,
          color: n.isCompleted ? Colors.grey : null,
        ),
      ),
      subtitle: Text(n.dateText, style: const TextStyle(fontSize: 12)),
      trailing: IconButton(
        tooltip: 'Delete',
        icon: const Icon(Icons.delete_outline),
        onPressed: () => _delete(i),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final primary = Theme.of(context).colorScheme.primary;
    final done = _notes.where((n) => n.isCompleted).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Vault'),
        actions: [
          IconButton(
            tooltip: 'Reset vault',
            icon: const Icon(Icons.delete_forever_outlined),
            onPressed: _resetVault,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ----- header: username with fallback -----
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: primary,
                          child: Text(
                            settings.displayName[0].toUpperCase(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hello, ${settings.displayName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text('Stored on this device, works offline',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ----- 1. theme -----
                _section('Appearance', Icons.palette_outlined, [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(settings.isDark
                        ? Icons.dark_mode
                        : Icons.light_mode_outlined),
                    title: const Text('Dark mode'),
                    subtitle: const Text("Key: 'app_theme_dark_mode'"),
                    value: settings.isDark,
                    onChanged: (v) =>
                        context.read<SettingsProvider>().setDarkMode(v),
                  ),
                ]),

                // ----- 2. username -----
                _section('Profile', Icons.person_outline, [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('name-field'),
                          controller: _nameController,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _saveName(),
                          decoration: const InputDecoration(
                            labelText: 'Your name',
                            hintText: 'Guest User',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        key: const ValueKey('save-name'),
                        onPressed: _saveName,
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(72, 56)),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                ]),

                // ----- 3. notes -----
                _section('Shopping notes  ·  $done / ${_notes.length} done',
                    Icons.checklist, [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('note-field'),
                          controller: _noteController,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _addNote(),
                          decoration: const InputDecoration(
                            labelText: 'New note',
                            hintText: 'e.g. Buy white sneakers, size 42',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filled(
                        key: const ValueKey('add-note'),
                        tooltip: 'Add note',
                        onPressed: _addNote,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_notes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text('No notes yet. Add the first one!',
                            style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant)),
                      ),
                    )
                  else
                    for (var i = 0; i < _notes.length; i++) _noteTile(i),
                ]),

                // ----- proof: raw JSON on disk -----
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    leading: const Icon(Icons.data_object),
                    title: const Text('Raw JSON saved on disk'),
                    subtitle: Text("Key: '${LocalStore.keyNotes}'",
                        style: const TextStyle(fontSize: 12)),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SelectableText(
                          _store.rawNotesJson ?? '(nothing saved yet)',
                          style: const TextStyle(
                              fontFamily: 'monospace', fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),

                // ----- cold restart guide -----
                _section('Cold restart test', Icons.restart_alt, const [
                  Text(
                    '1. Add 2 notes and switch dark mode on.\n'
                    '2. Save a username.\n'
                    '3. Force-kill the app (swipe it away / stop and run again).\n'
                    '4. Open it again: theme, name and notes are all back.',
                    style: TextStyle(height: 1.5),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
