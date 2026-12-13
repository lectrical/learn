/// One answer to a multiple-choice question.
class Answer {
  const Answer({required this.text, this.correct = false});

  final String text;
  final bool correct;

  @override
  bool operator ==(Object other) => other is Answer && other.text == text && other.correct == correct;

  @override
  int get hashCode => Object.hash(text, correct);

  @override
  String toString() => '${correct ? '✓' : '✗'} $text';
}

/// The kinds of further learning link. A new kind is one entry here, plus its
/// icon and wording in the app.
const linkTypes = ['video', 'website'];

/// A video or web page the author suggests for learning more about a question.
class FurtherLink {
  const FurtherLink({required this.type, required this.title, required this.url});

  /// One of [linkTypes].
  final String type;
  final String title;

  /// An https address; see `isSafeLink`.
  final String url;

  Map<String, Object?> toJson() => {'type': type, 'title': title, 'url': url};

  factory FurtherLink.fromJson(Map<String, Object?> json) =>
      FurtherLink(type: json['type'] as String, title: json['title'] as String, url: json['url'] as String);

  @override
  bool operator ==(Object other) =>
      other is FurtherLink && other.type == type && other.title == title && other.url == url;

  @override
  int get hashCode => Object.hash(type, title, url);

  @override
  String toString() => 'FurtherLink($type, $title, $url)';
}

/// "How to find it": the words in a question that say where to look, why the
/// answer is in that place, and the place a learner might open instead.
class FindNote {
  const FindNote({this.keys = const [], this.why, this.notHere, this.notHereWhy, this.index, this.place});

  /// Words or phrases from the question.
  final List<String> keys;
  final String? why;

  /// The tempting wrong place (a place id), and why it isn't that.
  final String? notHere;
  final String? notHereWhy;

  /// An entry in the book's index that leads to the place.
  final String? index;

  /// The question's place, when its reference doesn't give it (a place id).
  final String? place;

  bool get isEmpty =>
      keys.isEmpty && why == null && notHere == null && notHereWhy == null && index == null && place == null;

  Map<String, Object?> toJson() => {
    if (keys.isNotEmpty) 'keys': keys,
    'why': ?why,
    'notHere': ?notHere,
    'notHereWhy': ?notHereWhy,
    'index': ?index,
    'place': ?place,
  };

  factory FindNote.fromJson(Map<String, Object?> json) => FindNote(
    keys: [for (final k in (json['keys'] as List<Object?>? ?? const [])) k as String],
    why: json['why'] as String?,
    notHere: json['notHere'] as String?,
    notHereWhy: json['notHereWhy'] as String?,
    index: json['index'] as String?,
    place: json['place'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is FindNote &&
      _listEq(other.keys, keys) &&
      other.why == why &&
      other.notHere == notHere &&
      other.notHereWhy == notHereWhy &&
      other.index == index &&
      other.place == place;

  @override
  int get hashCode => Object.hash(Object.hashAll(keys), why, notHere, notHereWhy, index, place);
}

/// A multiple-choice question as stored in a section file.
class Question {
  const Question({
    required this.id,
    required this.sectionId,
    required this.question,
    required this.answers,
    this.image,
    this.keepOrder = false,
    this.hint,
    this.explanation,
    this.reference,
    this.find,
    this.further = const [],
    this.difficulty,
    this.tags = const [],
    this.labels = const [],
  });

  /// Stable id (`q-` + 8 hex). Empty when the file has no id yet.
  final String id;
  final String sectionId;
  final String question;

  /// Image path relative to the bank folder, e.g. `images/table-41-1.png`.
  final String? image;
  final List<Answer> answers;
  final bool keepOrder;
  final String? hint;
  final String? explanation;
  final String? reference;

  /// "How to find it", or null when not written yet.
  final FindNote? find;

  /// Videos and web pages for learning more, shown after the explanation.
  final List<FurtherLink> further;
  final int? difficulty;

  /// Ids of the bank's topics and skills (see [TagDef]).
  final List<String> tags;

  /// The author's own notes, such as `paper-q16`. Never shown to learners.
  final List<String> labels;

  /// The correct answer. Only call on a valid question.
  Answer get correctAnswer => answers.firstWhere((a) => a.correct);

  Question copyWith({
    String? id,
    String? sectionId,
    String? question,
    List<Answer>? answers,
    String? Function()? image,
    bool? keepOrder,
    String? Function()? hint,
    String? Function()? explanation,
    String? Function()? reference,
    FindNote? Function()? find,
    List<FurtherLink>? further,
    int? Function()? difficulty,
    List<String>? tags,
    List<String>? labels,
  }) => Question(
    id: id ?? this.id,
    sectionId: sectionId ?? this.sectionId,
    question: question ?? this.question,
    answers: answers ?? this.answers,
    image: image != null ? image() : this.image,
    keepOrder: keepOrder ?? this.keepOrder,
    hint: hint != null ? hint() : this.hint,
    explanation: explanation != null ? explanation() : this.explanation,
    reference: reference != null ? reference() : this.reference,
    find: find != null ? find() : this.find,
    further: further ?? this.further,
    difficulty: difficulty != null ? difficulty() : this.difficulty,
    tags: tags ?? this.tags,
    labels: labels ?? this.labels,
  );

  @override
  bool operator ==(Object other) =>
      other is Question &&
      other.id == id &&
      other.sectionId == sectionId &&
      other.question == question &&
      other.image == image &&
      _listEq(other.answers, answers) &&
      other.keepOrder == keepOrder &&
      other.hint == hint &&
      other.explanation == explanation &&
      other.reference == reference &&
      other.find == find &&
      _listEq(other.further, further) &&
      other.difficulty == difficulty &&
      _listEq(other.tags, tags) &&
      _listEq(other.labels, labels);

  @override
  int get hashCode => Object.hash(
    id,
    sectionId,
    question,
    image,
    Object.hashAll(answers),
    keepOrder,
    hint,
    explanation,
    reference,
    find,
    Object.hashAll(further),
    difficulty,
    Object.hashAll(tags),
    Object.hashAll(labels),
  );

  @override
  String toString() => 'Question($id, $question)';
}

/// A section ("category") in the bank's tree.
class SectionDef {
  const SectionDef({required this.id, required this.title, this.file, this.children = const [], this.share});

  final String id;
  final String title;

  /// Questions file relative to the bank folder, e.g. `sections/part-4.yaml`.
  final String? file;
  final List<SectionDef> children;

  /// A top-level section's share of the exam, as a percentage, or null.
  final int? share;

  SectionDef copyWith({String? title, String? Function()? file, List<SectionDef>? children, int? Function()? share}) =>
      SectionDef(
        id: id,
        title: title ?? this.title,
        file: file != null ? file() : this.file,
        children: children ?? this.children,
        share: share != null ? share() : this.share,
      );

  @override
  bool operator ==(Object other) =>
      other is SectionDef &&
      other.id == id &&
      other.title == title &&
      other.file == file &&
      other.share == share &&
      _listEq(other.children, children);

  @override
  int get hashCode => Object.hash(id, title, file, share, Object.hashAll(children));
}

/// A topic or skill that questions can be tagged with. Topics can have
/// smaller topics inside them; only the smallest ones go on questions.
class TagDef {
  const TagDef({required this.id, required this.title, this.children = const [], this.weight});

  final String id;
  final String title;
  final List<TagDef> children;

  /// How likely a topic is to be examined, 1 to 5, or null when not given. Skills have none.
  final int? weight;

  TagDef copyWith({String? title, List<TagDef>? children, int? Function()? weight}) => TagDef(
    id: id,
    title: title ?? this.title,
    children: children ?? this.children,
    weight: weight != null ? weight() : this.weight,
  );

  @override
  bool operator ==(Object other) =>
      other is TagDef &&
      other.id == id &&
      other.title == title &&
      other.weight == weight &&
      _listEq(other.children, children);

  @override
  int get hashCode => Object.hash(id, title, weight, Object.hashAll(children));
}

/// A Part, chapter or section in the bank's outline of the book, in our own
/// short words, with the places a learner might open instead.
class BookEntry {
  const BookEntry({required this.id, required this.title, this.confusedWith = const [], this.children = const []});

  /// A place id: `4`, `41`, `411` (see `placeFromId`).
  final String id;
  final String title;

  /// Place ids anywhere in the outline. Works both ways.
  final List<String> confusedWith;
  final List<BookEntry> children;

  @override
  bool operator ==(Object other) =>
      other is BookEntry &&
      other.id == id &&
      other.title == title &&
      _listEq(other.confusedWith, confusedWith) &&
      _listEq(other.children, children);

  @override
  int get hashCode => Object.hash(id, title, Object.hashAll(confusedWith), Object.hashAll(children));
}

/// One rule in the bank's "How the book is laid out" guide.
class GuideRule {
  const GuideRule({required this.title, required this.text, this.places = const []});

  final String title;
  final String text;

  /// Place ids the rule is about, for "Practise these".
  final List<String> places;

  @override
  bool operator ==(Object other) =>
      other is GuideRule && other.title == title && other.text == text && _listEq(other.places, places);

  @override
  int get hashCode => Object.hash(title, text, Object.hashAll(places));
}

/// The bank's own details, from `bank.yaml`.
class BankMeta {
  const BankMeta({
    required this.id,
    required this.title,
    this.description,
    this.colour = defaultColour,
    this.icon = defaultIcon,
    this.authors = const [],
    this.licence,
  });

  static const defaultColour = '#F5A623';
  static const defaultIcon = 'quiz';

  final String id;
  final String title;
  final String? description;
  final String colour;
  final String icon;
  final List<String> authors;
  final String? licence;

  BankMeta copyWith({
    String? title,
    String? Function()? description,
    String? colour,
    String? icon,
    List<String>? authors,
    String? Function()? licence,
  }) => BankMeta(
    id: id,
    title: title ?? this.title,
    description: description != null ? description() : this.description,
    colour: colour ?? this.colour,
    icon: icon ?? this.icon,
    authors: authors ?? this.authors,
    licence: licence != null ? licence() : this.licence,
  );

  @override
  bool operator ==(Object other) =>
      other is BankMeta &&
      other.id == id &&
      other.title == title &&
      other.description == description &&
      other.colour == colour &&
      other.icon == icon &&
      _listEq(other.authors, authors) &&
      other.licence == licence;

  @override
  int get hashCode => Object.hash(id, title, description, colour, icon, Object.hashAll(authors), licence);
}

/// One section of a mock test template.
class TestSection {
  const TestSection({required this.sectionId, required this.count});

  final String sectionId;
  final int count;

  @override
  bool operator ==(Object other) => other is TestSection && other.sectionId == sectionId && other.count == count;

  @override
  int get hashCode => Object.hash(sectionId, count);
}

/// A mock test template from `tests.yaml`.
/// How a mock test orders its questions: random, or like the real exam (book
/// order first, then mixed from [TestTemplate.mixFrom] on).
enum TestOrder { random, exam }

class TestTemplate {
  const TestTemplate({
    required this.id,
    required this.title,
    required this.timeLimitMinutes,
    required this.passMarkPercent,
    required this.sections,
    this.order = TestOrder.random,
    this.mixFrom,
  });

  final String id;
  final String title;
  final int timeLimitMinutes;
  final int passMarkPercent;
  final List<TestSection> sections;
  final TestOrder order;

  /// With exam order, the section from which questions come mixed.
  final String? mixFrom;

  int get questionCount => sections.fold(0, (sum, s) => sum + s.count);

  @override
  bool operator ==(Object other) =>
      other is TestTemplate &&
      other.id == id &&
      other.title == title &&
      other.timeLimitMinutes == timeLimitMinutes &&
      other.passMarkPercent == passMarkPercent &&
      other.order == order &&
      other.mixFrom == mixFrom &&
      _listEq(other.sections, sections);

  @override
  int get hashCode =>
      Object.hash(id, title, timeLimitMinutes, passMarkPercent, order, mixFrom, Object.hashAll(sections));
}

/// A whole question bank: details, section tree, questions and tests.
class Bank {
  const Bank({
    required this.meta,
    required this.sections,
    required this.questionsBySection,
    required this.tests,
    required this.folder,
    this.topics = const [],
    this.skills = const [],
    this.book = const [],
    this.guide = const [],
  });

  final BankMeta meta;
  final List<SectionDef> sections;

  /// Questions keyed by section id, in file order. Sections without a file
  /// have an empty list.
  final Map<String, List<Question>> questionsBySection;
  final List<TestTemplate> tests;

  /// Repo-relative folder, e.g. `banks/bs7671`.
  final String folder;

  /// The topics and skills questions can be tagged with, in display order.
  final List<TagDef> topics;
  final List<TagDef> skills;

  /// The bank's outline of the book, and its guide to how the book is laid out.
  final List<BookEntry> book;
  final List<GuideRule> guide;

  /// The outline entry with [id], at any level.
  BookEntry? bookEntry(String id) {
    BookEntry? find(List<BookEntry> list) {
      for (final e in list) {
        if (e.id == id) return e;
        final inner = find(e.children);
        if (inner != null) return inner;
      }
      return null;
    }

    return find(book);
  }

  /// Whether this bank lists its topics or skills. If it doesn't, the tags on
  /// its questions are free text.
  bool get hasTagLists => topics.isNotEmpty || skills.isNotEmpty;

  /// The topic (at either level) or skill with [id].
  TagDef? tagById(String id) {
    for (final t in [...topics, ...skills]) {
      if (t.id == id) return t;
      for (final child in t.children) {
        if (child.id == id) return child;
      }
    }
    return null;
  }

  /// The weight a topic has when none is given.
  static const defaultWeight = 3;

  /// Whether any of the bank's topics has a weight. If none has, picking ignores topics.
  bool get hasTopicWeights => topics.any((t) => t.weight != null || t.children.any((c) => c.weight != null));

  /// The weight of [question]'s highest-weighted topic, or [defaultWeight] when it has none.
  /// A smaller topic without a weight takes its parent's.
  int topicWeightOf(Question question) {
    int? best;
    for (final tag in question.tags) {
      for (final t in topics) {
        int? weight;
        if (t.id == tag) {
          weight = t.weight ?? defaultWeight;
        } else {
          for (final child in t.children) {
            if (child.id == tag) weight = child.weight ?? t.weight ?? defaultWeight;
          }
        }
        if (weight != null && (best == null || weight > best)) best = weight;
      }
    }
    return best ?? defaultWeight;
  }

  /// The id of the top-level section [sectionId] sits under (itself, if it is one).
  String topSectionOf(String sectionId) {
    for (final top in sections) {
      if (sectionAndDescendants(top.id).contains(sectionId)) return top.id;
    }
    return sectionId;
  }

  /// Every section, depth-first in display order.
  List<SectionDef> get flatSections {
    final out = <SectionDef>[];
    void walk(List<SectionDef> list) {
      for (final s in list) {
        out.add(s);
        walk(s.children);
      }
    }

    walk(sections);
    return out;
  }

  /// Every question, in section display order then file order.
  Iterable<Question> get allQuestions sync* {
    for (final s in flatSections) {
      yield* questionsBySection[s.id] ?? const [];
    }
  }

  Question? questionById(String id) {
    for (final q in allQuestions) {
      if (q.id == id) return q;
    }
    return null;
  }

  SectionDef? sectionById(String id) {
    for (final s in flatSections) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// The section's id plus the ids of everything below it.
  Set<String> sectionAndDescendants(String sectionId) {
    final start = sectionById(sectionId);
    if (start == null) return {};
    final out = <String>{};
    void walk(SectionDef s) {
      out.add(s.id);
      s.children.forEach(walk);
    }

    walk(start);
    return out;
  }
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
