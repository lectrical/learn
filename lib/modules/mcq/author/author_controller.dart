import 'dart:async';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/settings.dart';
import 'bank_editor.dart';

enum AuthorFilter { hasErrors, noExplanation, noHint }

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
  });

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
  StreamSubscription<FileSystemEvent>? _watch;
  Timer? _debounce;

  String get repoPath => ref.read(authorRepoPathProvider);
  BankEditor get editor => BankEditor(repoPath);

  @override
  AuthorState build() {
    ref.onDispose(() {
      _watch?.cancel();
      _debounce?.cancel();
    });
    Future.microtask(() async {
      await reload();
      _startWatching();
    });
    return const AuthorState();
  }

  void _startWatching() {
    final dir = Directory(repoPath);
    if (!dir.existsSync()) return;
    _watch = dir.watch(recursive: true).listen((event) {
      if (event.path.contains('${p.separator}.git')) return;
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 300), reload);
    });
  }

  Future<void> reload() async {
    final banksDir = Directory(p.join(repoPath, 'banks'));
    if (!await banksDir.exists()) {
      state = state.copyWith(banks: const [], repoMissing: true, loading: false);
      return;
    }
    final banks = await loadBanksRepo(DirectorySource(repoPath));
    var s = state.copyWith(banks: banks, repoMissing: false, loading: false);
    if (s.current == null && banks.isNotEmpty) {
      final first = banks.first;
      s = s.copyWith(folder: () => first.folder, sectionId: () => first.bank?.flatSections.firstOrNull?.id);
    }
    state = s;
  }

  /// Applies a change made through [editor] and shows the result.
  Future<void> apply(Future<LoadResult> Function(BankEditor editor) change) async {
    final result = await change(editor);
    final banks = [for (final b in state.banks) if (b.folder != result.folder) b, result]
      ..sort((a, b) => a.folder.compareTo(b.folder));
    state = state.copyWith(banks: banks);
  }

  void selectBank(String folder) => state = state.copyWith(
        folder: () => folder,
        sectionId: () => state.banks.firstWhere((b) => b.folder == folder).bank?.flatSections.firstOrNull?.id,
        questionId: () => null,
        creatingNew: false,
        selectedIds: const {},
        editorSerial: state.editorSerial + 1,
      );

  void selectSection(String folder, String sectionId) => state = state.copyWith(
        folder: () => folder,
        sectionId: () => sectionId,
        questionId: () => null,
        creatingNew: false,
        selectedIds: const {},
        search: '',
        editorSerial: state.editorSerial + 1,
      );

  void selectQuestion(String id) {
    final q = state.current?.bank?.questionById(id);
    state = state.copyWith(
      questionId: () => id,
      sectionId: q == null ? null : () => q.sectionId,
      creatingNew: false,
      editorSerial: state.editorSerial + 1,
    );
  }

  /// Opens a blank question in the current section.
  void newQuestion() {
    if (state.sectionId == null) return;
    state = state.copyWith(questionId: () => null, creatingNew: true, editorSerial: state.editorSerial + 1);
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

  void clearSelection() => state = state.copyWith(selectedIds: const {});
  void setSearch(String text) => state = state.copyWith(search: text);

  void toggleFilter(AuthorFilter f) {
    final next = {...state.filters};
    if (!next.remove(f)) next.add(f);
    state = state.copyWith(filters: next);
  }
}

final authorControllerProvider = NotifierProvider<AuthorController, AuthorState>(AuthorController.new);
