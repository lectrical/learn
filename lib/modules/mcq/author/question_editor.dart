import 'dart:async';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'author_controller.dart';
import 'bank_editor.dart';
import 'image_import.dart';
import 'phone_preview.dart';

/// Right pane: edit one question, with live checks and a phone preview.
/// Saves automatically 0.8 s after the last change when the question is
/// valid. Ctrl+S saves now; Ctrl+Enter saves and starts a new question.
class QuestionEditor extends ConsumerStatefulWidget {
  const QuestionEditor({super.key, required this.bank, required this.sectionId, this.question});

  final Bank bank;
  final String sectionId;

  /// The saved question, or null for a new one.
  final Question? question;

  @override
  ConsumerState<QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends ConsumerState<QuestionEditor> {
  final _text = TextEditingController();
  final _hint = TextEditingController();
  final _explanation = TextEditingController();
  final _reference = TextEditingController();
  final _tags = TextEditingController();
  final _questionFocus = FocusNode();
  final _answers = <TextEditingController>[];
  String _id = '';
  late String _sectionId;
  int? _correct;
  bool _keepOrder = false;
  int? _difficulty;
  String? _image;
  bool _previewExplanation = false;
  bool _dirty = false;
  String? _status;
  Timer? _autosave;

  late final AuthorController _controller = ref.read(authorControllerProvider.notifier);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _fill(widget.question);
    _controller.beforeLeave = _beforeLeave;
  }

  /// Before the author moves elsewhere: save a valid draft, or ask before
  /// throwing away one that can't be saved yet.
  Future<bool> _beforeLeave() async {
    _autosave?.cancel();
    if (!_dirty) return true;
    if (_problems(_draft()).isEmpty) return _save();
    if (!mounted) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text("This question has problems, so it can't be saved yet."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep editing')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Discard')),
        ],
      ),
    );
    return discard == true;
  }

  @override
  void didUpdateWidget(QuestionEditor old) {
    super.didUpdateWidget(old);
    // The file changed on disk (e.g. edited by an AI assistant) and there
    // are no unsaved edits here: show the new version.
    if (!_dirty && !_saving && widget.question != null && widget.question != _draft()) _fill(widget.question);
  }

  @override
  void dispose() {
    if (_controller.beforeLeave == _beforeLeave) _controller.beforeLeave = null;
    _autosave?.cancel();
    for (final c in [_text, _hint, _explanation, _reference, _tags, ..._answers]) {
      c.dispose();
    }
    _questionFocus.dispose();
    super.dispose();
  }

  void _fill(Question? q) {
    _id = q?.id ?? '';
    _sectionId = q?.sectionId ?? widget.sectionId;
    _text.text = q?.question ?? '';
    _hint.text = q?.hint ?? '';
    _explanation.text = q?.explanation ?? '';
    _reference.text = q?.reference ?? '';
    _tags.text = (q?.tags ?? const []).join(', ');
    for (final c in _answers) {
      c.dispose();
    }
    _answers
      ..clear()
      ..addAll([
        for (final a in q?.answers ?? List.filled(4, const Answer(text: ''))) TextEditingController(text: a.text),
      ]);
    final ci = q?.answers.indexWhere((a) => a.correct) ?? -1;
    _correct = ci < 0 ? null : ci;
    _keepOrder = q?.keepOrder ?? false;
    _difficulty = q?.difficulty;
    _image = q?.image;
    _dirty = false;
    _status = null;
  }

  String? _opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Question _draft() => Question(
    id: _id,
    sectionId: _sectionId,
    question: _text.text.trim(),
    answers: [for (var i = 0; i < _answers.length; i++) Answer(text: _answers[i].text.trim(), correct: i == _correct)],
    image: _image,
    keepOrder: _keepOrder,
    hint: _opt(_hint),
    explanation: _explanation.text.trim().isEmpty ? null : _explanation.text.trimRight(),
    reference: _opt(_reference),
    difficulty: _difficulty,
    tags: [
      for (final t in _tags.text.split(','))
        if (t.trim().isNotEmpty) t.trim().toLowerCase().replaceAll(' ', '-'),
    ],
  );

  String get _bankFolderPath =>
      p.joinAll([ref.read(authorControllerProvider.notifier).repoPath, ...widget.bank.folder.split('/')]);

  List<String> _problems(Question q) => [
    ...questionProblems(q),
    if (q.image != null && !File(p.joinAll([_bankFolderPath, ...q.image!.split('/')])).existsSync())
      'Image not found: ${q.image}',
  ];

  void _changed() {
    setState(() {
      _dirty = true;
      _status = null;
    });
    _autosave?.cancel();
    _autosave = Timer(const Duration(milliseconds: 800), () => _save());
  }

  /// Saves if valid. Returns whether it saved.
  Future<bool> _save() async {
    _autosave?.cancel();
    final q = _draft();
    if (_problems(q).isNotEmpty) {
      if (mounted) setState(() => _status = 'Not saved — fix the errors above');
      return false;
    }
    final String id;
    _saving = true;
    try {
      id = await _controller.saveQuestion(q);
    } on BankFileBrokenException catch (e) {
      if (mounted) setState(() => _status = e.message);
      return false;
    } finally {
      _saving = false;
    }
    if (!mounted) return true;
    setState(() {
      _id = id;
      // Anything typed while the save was running is still unsaved.
      _dirty = _draft() != q.copyWith(id: id);
      _status = _dirty ? null : 'Saved';
    });
    if (_dirty) _autosave = Timer(const Duration(milliseconds: 800), () => _save());
    return true;
  }

  /// Saves, then opens a blank question in the same section.
  Future<void> _saveAndNew() async {
    if (!await _save() || !mounted) return;
    await _controller.newQuestion();
  }

  Future<void> _setImage(String path) async {
    try {
      final rel = await importImage(_bankFolderPath, path);
      setState(() => _image = rel);
      _changed();
    } on FormatException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft();
    final problems = _problems(draft);
    final scheme = Theme.of(context).colorScheme;
    final sectionTitle = widget.bank.sectionById(_sectionId)?.title ?? _sectionId;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _saveAndNew,
      },
      child: Focus(
        autofocus: true,
        child: LayoutBuilder(
          builder: (context, box) {
            // The phone preview sits beside the editor when there is room;
            // otherwise it opens from a button so the fields stay wide enough.
            final showPreview = box.maxWidth >= 760;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _id.isEmpty ? 'New question in $sectionTitle' : 'Question $_id',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          if (!showPreview)
                            IconButton(
                              tooltip: 'Phone preview',
                              icon: const Icon(Icons.smartphone),
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (_) => Dialog(
                                  child: SizedBox(
                                    width: 340,
                                    height: 680,
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: PhonePreview(question: draft, bankFolderPath: _bankFolderPath),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (_id.isNotEmpty)
                            IconButton(
                              tooltip: 'Copy id',
                              icon: const Icon(Icons.copy, size: 18),
                              onPressed: () => Clipboard.setData(ClipboardData(text: _id)),
                            ),
                        ],
                      ),
                      // On its own line: messages such as "Fix the YAML error in …"
                      // can be long.
                      if (_status != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            _status!,
                            style: TextStyle(color: _status == 'Saved' ? scheme.primary : scheme.error),
                          ),
                        ),
                      if (problems.isNotEmpty)
                        Card(
                          color: scheme.errorContainer,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final m in problems) Text(m, style: TextStyle(color: scheme.onErrorContainer)),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      TextField(
                        key: const Key('q-text'),
                        controller: _text,
                        focusNode: _questionFocus,
                        autofocus: _id.isEmpty,
                        maxLines: null,
                        decoration: const InputDecoration(labelText: 'Question', border: OutlineInputBorder()),
                        onChanged: (_) => _changed(),
                      ),
                      const SizedBox(height: 12),
                      _imageField(scheme),
                      const SizedBox(height: 12),
                      Text('Answers (choose the correct one)', style: Theme.of(context).textTheme.labelLarge),
                      RadioGroup<int>(
                        groupValue: _correct,
                        onChanged: (v) {
                          setState(() => _correct = v);
                          _changed();
                        },
                        child: Column(
                          children: [
                            for (var i = 0; i < _answers.length; i++)
                              Padding(
                                // Room for each outlined field's floating label.
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    Radio<int>(key: Key('correct-$i'), value: i),
                                    Expanded(
                                      child: TextField(
                                        key: Key('answer-$i'),
                                        controller: _answers[i],
                                        decoration: InputDecoration(
                                          labelText: 'Answer ${String.fromCharCode(65 + i)}',
                                          isDense: true,
                                        ),
                                        onChanged: (_) => _changed(),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Move up',
                                      icon: const Icon(Icons.arrow_upward, size: 18),
                                      onPressed: i == 0 ? null : () => _swap(i, i - 1),
                                    ),
                                    IconButton(
                                      key: Key('remove-answer-$i'),
                                      tooltip: 'Remove answer',
                                      icon: const Icon(Icons.close, size: 18),
                                      onPressed: _answers.length <= 2 ? null : () => _removeAnswer(i),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_answers.length < 6)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              setState(() => _answers.add(TextEditingController()));
                              _changed();
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Add answer'),
                          ),
                        ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Keep answer order'),
                        subtitle: const Text('For answers like "All of the above"'),
                        value: _keepOrder,
                        onChanged: (v) {
                          setState(() => _keepOrder = v);
                          _changed();
                        },
                      ),
                      TextField(
                        controller: _hint,
                        decoration: const InputDecoration(
                          labelText: 'Hint (practice only)',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => _changed(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text('Explanation', style: Theme.of(context).textTheme.labelLarge),
                          const Spacer(),
                          TextButton(
                            onPressed: () => setState(() => _previewExplanation = !_previewExplanation),
                            child: Text(_previewExplanation ? 'Edit' : 'Preview'),
                          ),
                        ],
                      ),
                      if (_previewExplanation)
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            border: Border.all(color: scheme.outlineVariant),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: MarkdownBody(
                            data: _explanation.text.isEmpty ? '_(no explanation)_' : _explanation.text,
                          ),
                        )
                      else
                        TextField(
                          controller: _explanation,
                          maxLines: null,
                          minLines: 3,
                          decoration: const InputDecoration(
                            hintText: 'Why the answer is right. Markdown: **bold**, _italic_, lists.',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) => _changed(),
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _reference,
                        decoration: const InputDecoration(
                          labelText: 'Reference (e.g. Reg 411.3.2)',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => _changed(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int?>(
                              initialValue: _difficulty,
                              decoration: const InputDecoration(labelText: 'Difficulty', border: OutlineInputBorder()),
                              items: const [
                                DropdownMenuItem(value: null, child: Text('Not set')),
                                DropdownMenuItem(value: 1, child: Text('1 — Easy')),
                                DropdownMenuItem(value: 2, child: Text('2 — Medium')),
                                DropdownMenuItem(value: 3, child: Text('3 — Hard')),
                              ],
                              onChanged: (v) {
                                setState(() => _difficulty = v);
                                _changed();
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _sectionId,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Section', border: OutlineInputBorder()),
                              items: [
                                for (final s in widget.bank.flatSections)
                                  DropdownMenuItem(value: s.id, child: Text(s.title)),
                              ],
                              onChanged: (v) {
                                setState(() => _sectionId = v!);
                                _changed();
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tags,
                        decoration: const InputDecoration(
                          labelText: 'Tags (comma separated)',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => _changed(),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(onPressed: _save, child: const Text('Save (Ctrl+S)')),
                          OutlinedButton(
                            onPressed: _saveAndNew,
                            child: const Text('Save and add another (Ctrl+Enter)'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (showPreview)
                  SizedBox(
                    width: 300,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: PhonePreview(question: draft, bankFolderPath: _bankFolderPath),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _imageField(ColorScheme scheme) {
    return DropTarget(
      onDragDone: (d) {
        if (d.files.isNotEmpty) _setImage(d.files.first.path);
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            const Icon(Icons.image_outlined),
            const SizedBox(width: 8),
            Expanded(child: Text(_image ?? 'No image — drop a picture here, or choose one')),
            TextButton(
              onPressed: () async {
                final f = await FilePicker.pickFile(type: FileType.image);
                if (f?.path != null) await _setImage(f!.path!);
              },
              child: const Text('Choose'),
            ),
            if (_image != null)
              TextButton(
                onPressed: () {
                  setState(() => _image = null);
                  _changed();
                },
                child: const Text('Remove'),
              ),
          ],
        ),
      ),
    );
  }

  void _swap(int a, int b) {
    setState(() {
      final t = _answers[a];
      _answers[a] = _answers[b];
      _answers[b] = t;
      if (_correct == a) {
        _correct = b;
      } else if (_correct == b) {
        _correct = a;
      }
    });
    _changed();
  }

  void _removeAnswer(int i) {
    setState(() {
      _answers.removeAt(i).dispose();
      if (_correct == i) {
        _correct = null;
      } else if (_correct != null && _correct! > i) {
        _correct = _correct! - 1;
      }
    });
    _changed();
  }
}
