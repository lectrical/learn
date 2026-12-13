import 'dart:async';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:path/path.dart' as p;

import '../../../core/settings.dart';
import 'bank_editor.dart';

enum AuthorFilter { hasErrors, noExplanation, noHint, unchecked }

/// The label on a question Claude drafted, until the owner has checked it.
const draftLabel = 'claude-draft';

/// What the author area is showing.
class AuthorState {
  const AuthorState({
    this.banks = const [],
    this.folder,
    this.sectionId,
    this.questionId,
    this.creatingNew = false,
    this.search = '',
    this.filters = const {},
    this.selectedIds = const {},
    this.repoMissing = false,
    this.loading = true,
    this.editorSerial = 0,
    this.newReference = '',
  });

  /// The reference a new question starts with (from the coverage screen), or ''.
  final String newReference;

  /// Changes whenever the author deliberately opens a question or starts a new
  /// one, so the editor resets then, and only then (not after an autosave).
  final int editorSerial;

  final List<LoadResult> banks;
  final String? folder;
  final String? sectionId;
  final String? questionId;

  /// The editor is showing a new, unsaved question.
  final bool creatingNew;
  final String search;
  final Set<AuthorFilter> filters;

  /// Questions ticked in the list for Move, Tag or Delete.
  final Set<String> selectedIds;
  final bool repoMissing;
  final bool loading;

  LoadResult? get current {
    for (final b in banks) {
      if (b.folder == folder) return b;
    }
    return null;
  }

  AuthorState copyWith({
    List<LoadResult>? banks,
    String? Function()? folder,
    String? Function()? sectionId,
    String? Function()? questionId,
    bool? creatingNew,
    String? search,
    Set<AuthorFilter>? filters,
    Set<String>? selectedIds,
    bool? repoMissing,
    bool? loading,
    int? editorSerial,
    String? newReference,
  }) =>
      AuthorState(
        banks: banks ?? this.banks,
        folder: folder != null ? folder() : this.folder,
        sectionId: sectionId != null ? sectionId() : this.sectionId,
        questionId: questionId != null ? questionId() : this.questionId,
        creatingNew: creatingNew ?? this.creatingNew,
        search: search ?? this.search,
        filters: filters ?? this.filters,
        selectedIds: selectedIds ?? this.selectedIds,
        newReference: newReference ?? this.newReference,
        repoMissing: repoMissing ?? this.repoMissing,
        loading: loading ?? this.loading,
        editorSerial: editorSerial ?? this.editorSerial,
      );
}

/// The local banks repo the author edits.
final authorRepoPathProvider = Provider<String>((ref) => ref.watch(settingsProvider).localBanksPath);

/// Loads the author's banks, keeps the selection, and reloads whenever a file
/// in the repo changes, including changes made by hand or by an AI assistant.
class AuthorController extends Notifier<AuthorState> {
  /// The latest problem to show the author (e.g. a file that must be fixed
  /// first). The shell shows it as a snackbar.
  final error = ValueNotifier<String?>(null);

  StreamSubscription<FileSystemEvent>? _watch;
  Timer? _debounce;

  /// The repo folder, read once when the controller is built.
  late String repoPath;
  BankEditor get editor => BankEditor(repoPath);

  @override
  AuthorState build() {
    repoPath = ref.watch(authorRepoPathProvider);
    ref.onDispose(() {
      _watch?.cancel();
      _debounce?.cancel();
    });
    Future.microtask(() async {
      if (!ref.mounted) return;
      await reload();
      if (ref.mounted) _startWatching();
    });
    return const AuthorState();
  }

  void _startWatching() {
    final dir = Directory(repoPath);
    if (_watch != null || !dir.existsSync()) return;
    _watch = dir.watch(recursive: true).listen((event) {
      if (event.path.contains('${p.separator}.git')) return;
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 300), reload);
    });
  }

  Future<void> reload() async {
    if (!ref.mounted) return;
    final banksDir = Directory(p.join(repoPath, 'banks'));
    if (!await banksDir.exists()) {
      state = state.copyWith(banks: const [], repoMissing: true, loading: false);
      return;
    }
    final List<LoadResult> banks;
    try {
      banks = await loadBanksRepo(DirectorySource(repoPath));
    } catch (e) {
      error.value = "Couldn't read the banks folder: $e";
      state = state.copyWith(loading: false);
      return;
    }
    if (!ref.mounted) return;
    // The folder may have just appeared (e.g. after Clone): start live reload.
    _startWatching();
    var s = state.copyWith(banks: banks, repoMissing: false, loading: false);
    if (s.current == null && banks.isNotEmpty) {
      final first = banks.first;
      s = s.copyWith(folder: () => first.folder, sectionId: () => first.bank?.flatSections.firstOrNull?.id);
    }
    state = s;
  }

  /// Applies a change made through [editor] and shows the result.
  Future<void> apply(Future<LoadResult> Function(BankEditor editor) change) async {
    final LoadResult result;
    try {
      result = await change(editor);
    } on BankFileBrokenException catch (e) {
      error.value = e.message;
      await reload();
      return;
    }
    // The author area may have closed while the change was being saved.
    if (!ref.mounted) return;
    final banks = [for (final b in state.banks) if (b.folder != result.folder) b, result]
      ..sort((a, b) => a.folder.compareTo(b.folder));
    state = state.copyWith(banks: banks);
  }

  /// Set by the open editor: saves a valid draft, or asks before throwing
  /// away an invalid one. Returns false to stay put.
  Future<bool> Function()? beforeLeave;

  Future<bool> _mayLeave() async => beforeLeave == null || await beforeLeave!();

  Future<void> selectBank(String folder) async {
    if (!await _mayLeave()) return;
    state = state.copyWith(
        folder: () => folder,
        sectionId: () => state.banks.firstWhere((b) => b.folder == folder).bank?.flatSections.firstOrNull?.id,
        questionId: () => null,
        creatingNew: false,
        selectedIds: const {},
        editorSerial: state.editorSerial + 1,
      );
  }

  Future<void> selectSection(String folder, String sectionId) async {
    if (!await _mayLeave()) return;
    state = state.copyWith(
        folder: () => folder,
        sectionId: () => sectionId,
        questionId: () => null,
        creatingNew: false,
        selectedIds: const {},
        search: '',
        editorSerial: state.editorSerial + 1,
      );
  }

  Future<void> selectQuestion(String id) async {
    if (!await _mayLeave()) return;
    final q = state.current?.bank?.questionById(id);
    state = state.copyWith(
      questionId: () => id,
      sectionId: q == null ? null : () => q.sectionId,
      creatingNew: false,
      editorSerial: state.editorSerial + 1,
    );
  }

  /// Opens a blank question in the current section, starting with [reference] when given.
  Future<void> newQuestion({String reference = ''}) async {
    if (state.sectionId == null) return;
    if (!await _mayLeave()) return;
    state = state.copyWith(
      questionId: () => null,
      creatingNew: true,
      newReference: reference,
      editorSerial: state.editorSerial + 1,
    );
  }

  /// Saves the question being edited; a new one is then selected by its id.
  Future<String> saveQuestion(Question q) async {
    final result = await editor.saveQuestion(state.folder!, q);
    await apply((_) async => result);
    final saved = q.id.isEmpty ? result.bank!.questionsBySection[q.sectionId]!.last.id : q.id;
    state = state.copyWith(questionId: () => saved, sectionId: () => q.sectionId, creatingNew: false);
    return saved;
  }

  void toggleSelected(String id, {List<String>? rangeFrom}) {
    final next = {...state.selectedIds};
    if (rangeFrom != null) {
      next.addAll(rangeFrom);
    } else if (!next.remove(id)) {
      next.add(id);
    }
    state = state.copyWith(selectedIds: next);
  }

  /// Ticks every one of [ids] (the questions on show), or, when they are all
  /// ticked already, unticks them. Others stay as they are.
  void toggleAll(List<String> ids) {
    final all = ids.every(state.selectedIds.contains);
    state = state.copyWith(
      selectedIds: all ? state.selectedIds.difference(ids.toSet()) : {...state.selectedIds, ...ids},
    );
  }

  void clearSelection() => state = state.copyWith(selectedIds: const {});
  void setSearch(String text) => state = state.copyWith(search: text);

  void toggleFilter(AuthorFilter f) {
    final next = {...state.filters};
    if (!next.remove(f)) next.add(f);
    state = state.copyWith(filters: next);
  }
}

final authorControllerProvider = NotifierProvider<AuthorController, AuthorState>(AuthorController.new);
