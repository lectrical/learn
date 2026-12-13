import 'dart:async';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/area_box.dart';
import '../../../core/widgets/dialogs.dart';
import '../learn/mcq_providers.dart';
import '../learn/widgets/panels.dart';
import 'author_controller.dart';
import 'regulation_panel.dart';
import 'bank_editor.dart';
import 'image_import.dart';
import 'phone_preview.dart';
import 'tag_picker.dart';
import '../engine/place_choices.dart';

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

  /// How to find it: key words (separated by commas), why here, the place it
  /// gets mixed up with and why not, and the word to look up in the index.
  final _findKeys = TextEditingController();
  final _findWhy = TextEditingController();
  final _findNotHere = TextEditingController();
  final _findNotHereWhy = TextEditingController();
  final _findIndex = TextEditingController();
  List<TextEditingController> get _findFields => [_findKeys, _findWhy, _findNotHere, _findNotHereWhy, _findIndex];

  /// A place the author set by hand, kept as it is (the editor has no field for it).
  String? _findPlace;

  /// The tags of a bank with no topics or skills, separated by commas.
  final _tags = TextEditingController();

  /// The topics and skills of a bank that has them.
  var _tagIds = <String>[];
  final _labels = TextEditingController();
  final _questionFocus = FocusNode();
  final _answers = <TextEditingController>[];
  final _links = <_LinkFields>[];
  String _id = '';
  late String _sectionId;
  int? _correct;
  bool _keepOrder = false;
  int? _difficulty;
  String? _image;
  bool _previewExplanation = false;
  bool _dirty = false;
  String? _status;

  /// The draft as last seen, so cursor moves and the code filling the fields
  /// don't count as edits.
  Question? _seen;
  bool _filling = false;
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
    return confirmDialog(
      context,
      title: 'Discard changes?',
      body: "This question has problems, so it can't be saved yet.",
      cancel: 'Keep editing',
      confirm: 'Discard',
      destructive: true,
    );
  }

  @override
  void didUpdateWidget(QuestionEditor old) {
    super.didUpdateWidget(old);
    // The bank's first topic or skill turned the tags into labels: an unsaved
    // edit must not turn them back.
    final q = widget.question;
    if (q != null && !old.bank.hasTagLists && widget.bank.hasTagLists) {
      _filling = true;
      _tagIds = [...q.tags];
      _labels.text = q.labels.join(', ');
      _filling = false;
    }
    // A topic was deleted or split while this question had unsaved edits:
    // tags that weren't edited here follow the file.
    final before = old.question;
    if (q != null && before != null && q.id == before.id && listEquals(_tagIds, before.tags)) _tagIds = [...q.tags];
    // The file changed on disk (e.g. edited by an AI assistant) and there
    // are no unsaved edits here: show the new version.
    if (!_dirty && !_saving && widget.question != null && widget.question != _draft()) _fill(widget.question);
  }

  @override
  void dispose() {
    if (_controller.beforeLeave == _beforeLeave) _controller.beforeLeave = null;
    _autosave?.cancel();
    for (final c in [_text, _hint, _explanation, _reference, _tags, _labels, ..._findFields, ..._answers]) {
      c.dispose();
    }
    for (final l in _links) {
      l.dispose();
    }
    _questionFocus.dispose();
    super.dispose();
  }

  void _fill(Question? q) {
    _filling = true;
    _id = q?.id ?? '';
    _sectionId = q?.sectionId ?? widget.sectionId;
    _text.text = q?.question ?? '';
    _hint.text = q?.hint ?? '';
    _explanation.text = q?.explanation ?? '';
    _reference.text = q?.reference ?? (q == null ? ref.read(authorControllerProvider).newReference : '');
    _findKeys.text = (q?.find?.keys ?? const []).join(', ');
    _findWhy.text = q?.find?.why ?? '';
    _findNotHere.text = q?.find?.notHere ?? '';
    _findNotHereWhy.text = q?.find?.notHereWhy ?? '';
    _findIndex.text = q?.find?.index ?? '';
    _findPlace = q?.find?.place;
    _tags.text = (q?.tags ?? const []).join(', ');
    _tagIds = [...?q?.tags];
    _labels.text = (q?.labels ?? const []).join(', ');
    for (final c in _answers) {
      c.dispose();
    }
    _answers
      ..clear()
      ..addAll([
        for (final a in q?.answers ?? List.filled(4, const Answer(text: ''))) TextEditingController(text: a.text),
      ]);
    for (final l in _links) {
      l.dispose();
    }
    _links
      ..clear()
      ..addAll([for (final l in q?.further ?? const <FurtherLink>[]) _LinkFields(l)]);
    final ci = q?.answers.indexWhere((a) => a.correct) ?? -1;
    _correct = ci < 0 ? null : ci;
    _keepOrder = q?.keepOrder ?? false;
    _difficulty = q?.difficulty;
    _image = q?.image;
    _dirty = false;
    _status = null;
    _filling = false;
    _seen = _draft();
  }

  /// A text field changed: count it only when the question itself changed.
  void _fieldChanged(TextEditingValue _) {
    if (_filling || _draft() == _seen) return;
    _changed();
  }

  String? _opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  /// The How to find it note, or null when every field is empty.
  FindNote? _findNote() {
    final note = FindNote(
      keys: [
        for (final k in _findKeys.text.split(','))
          if (k.trim().isNotEmpty) k.trim(),
      ],
      why: _opt(_findWhy),
      notHere: _opt(_findNotHere),
      notHereWhy: _opt(_findNotHereWhy),
      index: _opt(_findIndex),
      place: _findPlace,
    );
    return note.isEmpty ? null : note;
  }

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
    further: [for (final l in _links) l.link],
    find: _findNote(),
    difficulty: _difficulty,
    tags: widget.bank.hasTagLists
        ? _tagIds
        : [
            for (final t in _tags.text.split(','))
              if (t.trim().isNotEmpty) t.trim().toLowerCase().replaceAll(' ', '-'),
          ],
    labels: [
      for (final l in _labels.text.split(','))
        if (l.trim().isNotEmpty) l.trim(),
    ],
  );

  String get _bankFolderPath =>
      p.joinAll([ref.read(authorControllerProvider.notifier).repoPath, ...widget.bank.folder.split('/')]);

  List<String> _problems(Question q) => [
    ...questionProblems(q),
    if (widget.bank.hasTagLists) ...tagProblems(q.tags, widget.bank.tagById),
    if (q.image != null && !File(p.joinAll([_bankFolderPath, ...q.image!.split('/')])).existsSync())
      'Image not found: ${q.image}',
  ];

  void _changed() {
    _seen = _draft();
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
      if (mounted) showToast(context, e.message);
    }
  }

  FTextFieldControl _field(TextEditingController c) => .managed(controller: c, onChange: _fieldChanged);

  @override
  Widget build(BuildContext context) {
    final draft = _draft();
    final problems = _problems(draft);
    final c = context.colours;
    final type = context.theme.typography.body;
    final sectionTitle = widget.bank.sectionById(_sectionId)?.title ?? _sectionId;
    final label = type.sm.copyWith(fontWeight: FontWeight.w600, color: c.text);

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
                              style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text),
                            ),
                          ),
                          if (!showPreview)
                            FButton.icon(
                              variant: .ghost,
                              semanticsLabel: 'Phone preview',
                              onPress: () => showFDialog<void>(
                                context: context,
                                builder: (context, style, animation) => FDialog(
                                  animation: animation,
                                  builder: (context, style) => SizedBox(
                                    width: 340,
                                    height: 680,
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: PhonePreview(question: draft, bankFolderPath: _bankFolderPath),
                                    ),
                                  ),
                                ),
                              ),
                              child: const Icon(FLucideIcons.smartphone),
                            ),
                          if (_id.isNotEmpty)
                            FButton.icon(
                              variant: .ghost,
                              semanticsLabel: 'Copy id',
                              onPress: () => Clipboard.setData(ClipboardData(text: _id)),
                              child: const Icon(FLucideIcons.copy, size: 18),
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
                            style: TextStyle(color: _status == 'Saved' ? c.correctText : c.wrongText),
                          ),
                        ),
                      if (problems.isNotEmpty)
                        StatusBox(
                          status: c.wrong,
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [for (final m in problems) Text(m)],
                          ),
                        ),
                      const SizedBox(height: 8),
                      AreaBox(area: Area.violet, title: 'Question and answers', children: [
                        FTextField.multiline(
                          key: const Key('q-text'),
                          control: _field(_text),
                          focusNode: _questionFocus,
                          autofocus: _id.isEmpty,
                          label: const Text('Question'),
                          minLines: 2,
                        ),
                        const SizedBox(height: 12),
                        _imageField(),
                        const SizedBox(height: 12),
                        Text('Answers (choose the correct one)', style: label),
                        for (var i = 0; i < _answers.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                FRadio(
                                  key: Key('correct-$i'),
                                  semanticsLabel: 'Answer ${String.fromCharCode(65 + i)} is correct',
                                  value: _correct == i,
                                  onChange: (_) {
                                    setState(() => _correct = i);
                                    _changed();
                                  },
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FTextField(
                                    key: Key('answer-$i'),
                                    control: _field(_answers[i]),
                                    hint: 'Answer ${String.fromCharCode(65 + i)}',
                                  ),
                                ),
                                FButton.icon(
                                  variant: .ghost,
                                  semanticsLabel: 'Move up',
                                  onPress: i == 0 ? null : () => _swap(i, i - 1),
                                  child: const Icon(FLucideIcons.arrowUp, size: 18),
                                ),
                                FButton.icon(
                                  key: Key('remove-answer-$i'),
                                  variant: .ghost,
                                  semanticsLabel: 'Remove answer',
                                  onPress: _answers.length <= 2 ? null : () => _removeAnswer(i),
                                  child: const Icon(FLucideIcons.x, size: 18),
                                ),
                              ],
                            ),
                          ),
                        if (_answers.length < 6)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: FButton(
                              variant: .ghost,
                              mainAxisSize: MainAxisSize.min,
                              onPress: () {
                                setState(() => _answers.add(TextEditingController()));
                                _changed();
                              },
                              prefix: const Icon(FLucideIcons.plus),
                              child: const Text('Add answer'),
                            ),
                          ),
                        const SizedBox(height: 8),
                        FSwitch(
                          label: const Text('Keep answer order'),
                          description: const Text('For answers like "All of the above"'),
                          semanticsLabel: 'Keep answer order',
                          value: _keepOrder,
                          onChange: (v) {
                            setState(() => _keepOrder = v);
                            _changed();
                          },
                        ),
                      ]),
                      AreaBox(area: Area.pink, title: 'Help for the learner', children: [
                        FTextField(control: _field(_hint), label: const Text('Hint (practice only)')),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text('Explanation', style: label),
                            const Spacer(),
                            FButton(
                              variant: .ghost,
                              size: .sm,
                              mainAxisSize: MainAxisSize.min,
                              onPress: () => setState(() => _previewExplanation = !_previewExplanation),
                              child: Text(_previewExplanation ? 'Edit' : 'Preview'),
                            ),
                          ],
                        ),
                        if (_previewExplanation)
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: c.background,
                              border: Border.all(color: c.border),
                              borderRadius: corners,
                            ),
                            child: MarkdownBody(
                              data: _explanation.text.isEmpty ? '_(no explanation)_' : _explanation.text,
                              styleSheet: explanationStyle(context),
                            ),
                          )
                        else
                          FTextField.multiline(
                            control: _field(_explanation),
                            minLines: 3,
                            hint: 'Why the answer is right. Markdown: **bold**, _italic_, lists.',
                          ),
                      ]),
                      AreaBox(area: Area.coral, title: 'Source', children: [
                        FTextField(
                          key: const Key('q-reference'),
                          control: _field(_reference),
                          label: const Text('Reference (e.g. Reg 411.3.2)'),
                        ),
                        _PlaceReadout(reference: _reference.text, findPlace: _findPlace),
                        const SizedBox(height: 8),
                        RegulationPanel(reference: _reference.text),
                        const SizedBox(height: 12),
                        Text('Further learning (videos and websites, shown after the explanation)', style: label),
                        for (var i = 0; i < _links.length; i++) _linkRow(i),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FButton(
                            variant: .ghost,
                            mainAxisSize: MainAxisSize.min,
                            onPress: () {
                              const blank = FurtherLink(type: 'video', title: '', url: '');
                              setState(() => _links.add(_LinkFields(blank)));
                              _changed();
                            },
                            prefix: const Icon(FLucideIcons.plus),
                            child: const Text('Add link'),
                          ),
                        ),
                      ]),
                      AreaBox(area: Area.violet, title: 'How to find it', children: [
                        FTextField(
                          key: const Key('find-keys'),
                          control: _field(_findKeys),
                          label: const Text('Key words (separated by commas, each in the question)'),
                        ),
                        const SizedBox(height: 8),
                        FTextField(key: const Key('find-why'), control: _field(_findWhy), label: const Text('Why here')),
                        const SizedBox(height: 8),
                        FTextField(
                          key: const Key('find-not-here'),
                          control: _field(_findNotHere),
                          label: const Text('Not here (the place it gets mixed up with, e.g. 533)'),
                        ),
                        const SizedBox(height: 8),
                        FTextField(
                          key: const Key('find-not-here-why'),
                          control: _field(_findNotHereWhy),
                          label: const Text('Why not'),
                        ),
                        const SizedBox(height: 8),
                        FTextField(
                          key: const Key('find-index'),
                          control: _field(_findIndex),
                          label: const Text('Index word'),
                        ),
                      ]),
                      AreaBox(area: Area.slate, title: 'Filing', children: [
                        Text('Difficulty', style: label),
                        const SizedBox(height: 6),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final (d, name) in const [(null, 'Not set'), (1, '1 — Easy'), (2, '2 — Medium'), (3, '3 — Hard')])
                            ChoicePill(
                              label: name,
                              selected: _difficulty == d,
                              onPress: () {
                                setState(() => _difficulty = d);
                                _changed();
                              },
                            ),
                      ]),
                      const SizedBox(height: 12),
                      FSelect<String>(
                        label: const Text('Section'),
                        items: sectionChoices(widget.bank),
                        control: .lifted(
                          value: _sectionId,
                          onChange: (v) {
                            if (v == null) return;
                            setState(() => _sectionId = v);
                            _changed();
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (widget.bank.hasTagLists)
                        for (final kind in TagKind.values)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: TagPicker(
                              bank: widget.bank,
                              kind: kind,
                              selected: _tagIds,
                              onChanged: (ids) {
                                setState(() => _tagIds = ids);
                                _changed();
                              },
                            ),
                          )
                      else ...[
                        FTextField(
                          key: const Key('tags'),
                          control: _field(_tags),
                          label: const Text('Tags (comma separated)'),
                        ),
                        const SizedBox(height: 12),
                      ],
                      FTextField(
                        key: const Key('labels'),
                        control: _field(_labels),
                        label: const Text('Labels (your own notes, comma separated; learners never see them)'),
                      ),
                      if (_labelList().contains(draftLabel)) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FButton(
                            variant: .outline,
                            size: .sm,
                            mainAxisSize: MainAxisSize.min,
                            prefix: const Icon(FLucideIcons.check),
                            onPress: _markChecked,
                            child: const Text('Mark checked'),
                          ),
                        ),
                      ],
                      ]),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FButton(mainAxisSize: MainAxisSize.min, onPress: _save, child: const Text('Save (Ctrl+S)')),
                          FButton(
                            variant: .outline,
                            mainAxisSize: MainAxisSize.min,
                            onPress: _saveAndNew,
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
                    child: ColoredBox(
                      key: const Key('pane-preview'),
                      color: c.midShade,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: PhonePreview(question: draft, bankFolderPath: _bankFolderPath),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _imageField() {
    final c = context.colours;
    return DropTarget(
      onDragDone: (d) {
        if (d.files.isNotEmpty) _setImage(d.files.first.path);
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: c.background,
          border: Border.all(color: c.border),
          borderRadius: corners,
        ),
        child: Row(
          children: [
            Icon(FLucideIcons.image, color: c.mutedText),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_image ?? 'No image — drop a picture here, or choose one', style: TextStyle(color: c.text)),
            ),
            FButton(
              variant: .ghost,
              size: .sm,
              mainAxisSize: MainAxisSize.min,
              onPress: () async {
                final f = await FilePicker.pickFile(type: FileType.image);
                if (f?.path != null) await _setImage(f!.path!);
              },
              child: const Text('Choose'),
            ),
            if (_image != null)
              FButton(
                variant: .ghost,
                size: .sm,
                mainAxisSize: MainAxisSize.min,
                onPress: () {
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

  /// One further learning link: its type, title and address, and buttons to
  /// move it up or remove it.
  Widget _linkRow(int i) {
    final l = _links[i];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (type, name) in const [('video', 'Video'), ('website', 'Website')])
                  ChoicePill(
                    key: Key('link-type-$i-$type'),
                    label: name,
                    selected: l.type == type,
                    onPress: () {
                      setState(() => l.type = type);
                      _changed();
                    },
                  ),
              ]),
            ),
            FButton.icon(
              key: Key('link-up-$i'),
              variant: .ghost,
              semanticsLabel: 'Move link up',
              onPress: i == 0
                  ? null
                  : () {
                      setState(() => _links.insert(i - 1, _links.removeAt(i)));
                      _changed();
                    },
              child: const Icon(FLucideIcons.arrowUp, size: 18),
            ),
            FButton.icon(
              key: Key('remove-link-$i'),
              variant: .ghost,
              semanticsLabel: 'Remove link',
              onPress: () {
                setState(() => _links.removeAt(i).dispose());
                _changed();
              },
              child: const Icon(FLucideIcons.x, size: 18),
            ),
          ]),
          const SizedBox(height: 6),
          FTextField(
            key: Key('link-title-$i'),
            control: _field(l.title),
            hint: 'Title, e.g. Disconnection times explained',
          ),
          const SizedBox(height: 6),
          FTextField(key: Key('link-url-$i'), control: _field(l.url), hint: 'Address, starting https://'),
        ],
      ),
    );
  }

  List<String> _labelList() => [
    for (final l in _labels.text.split(','))
      if (l.trim().isNotEmpty) l.trim(),
  ];

  /// A drafted question has been checked: its draft label goes, the others stay.
  void _markChecked() {
    setState(() => _labels.text = _labelList().where((l) => l != draftLabel).join(', '));
    _changed();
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

/// The fields of one further learning link in the editor.
class _LinkFields {
  _LinkFields(FurtherLink l)
    : type = l.type,
      title = TextEditingController(text: l.title),
      url = TextEditingController(text: l.url);

  String type;
  final TextEditingController title;
  final TextEditingController url;

  FurtherLink get link => FurtherLink(type: type, title: title.text.trim(), url: url.text.trim());

  void dispose() {
    title.dispose();
    url.dispose();
  }
}

/// Where the reference sits in the book ("Part 4 › Chapter 41 › Section 411"),
/// or a warning when it can't be read. Nothing while the reference is empty.
class _PlaceReadout extends StatelessWidget {
  const _PlaceReadout({required this.reference, this.findPlace});

  final String reference;

  /// A place set by hand in the question's find note: it wins over the reference.
  final String? findPlace;

  @override
  Widget build(BuildContext context) {
    final own = findPlace == null ? null : placeFromId(findPlace!);
    if (reference.trim().isEmpty && own == null) return const SizedBox.shrink();
    final c = context.colours;
    final type = context.theme.typography.body;
    final place = own ?? placeOf(reference);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(children: [
        Icon(place == null ? FLucideIcons.triangleAlert : FLucideIcons.map, size: 16, color: place == null ? c.flag : c.mutedText),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            place == null ? "Can't read this reference" : placePath(place.deepest),
            style: type.sm.copyWith(color: place == null ? c.text : c.mutedText),
          ),
        ),
      ]),
    );
  }
}
