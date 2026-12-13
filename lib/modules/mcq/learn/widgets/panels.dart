import 'dart:math' as math;

import 'package:bank_format/bank_format.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/layout.dart';
import '../../../../core/links.dart';
import '../../../../core/palette.dart';
import '../../../../core/widgets/app_page.dart';
import '../../engine/place_choices.dart';
import '../../engine/snapshot.dart';

/// The "Where to look" hint for [s], one step per tap: the Part, the chapter,
/// the section, then the author's hint. Steps the learner has just answered
/// in the drill are left out. Just the author's hint when the place isn't known.
List<String> hintLadder(Bank? bank, QuestionSnapshot s) {
  final place = s.place == null ? null : placeFromId(s.place!);
  final hint = s.hint;
  if (place == null) return [?hint];
  String label(String id) => bank == null ? placeName(id) : placeLabel(bank, id);
  final drilledChapter = s.chapterStep != null;
  final drilledSection = s.sectionStep != null;
  return [
    if (!drilledChapter) label(place.part),
    if (!drilledChapter && place.chapter != null) label(place.chapter!),
    if (!drilledSection && place.section != null) label(place.section!),
    ?hint,
  ];
}

/// The practice-mode hint, as far as the learner has asked for it.
class HintPanel extends StatelessWidget {
  const HintPanel({super.key, required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: StatusBox(
        status: c.hint,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(FLucideIcons.lightbulb, color: c.hint),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, step) in steps.indexed)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
                      child: Text(keepUnitsTogether(step)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Right or wrong, then why: the reference (the reg), the explanation
/// (Markdown), and any further learning links, closed until tapped.
class ExplanationPanel extends StatelessWidget {
  const ExplanationPanel({
    super.key,
    required this.correct,
    this.explanation,
    this.reference,
    this.further = const [],
    this.place,
    this.find,
  });

  final bool correct;
  final String? explanation;
  final String? reference;
  final List<FurtherLink> further;

  /// Where the answer is in the book (a place id), and the author's note on
  /// how to find it: shown as "How to find it".
  final String? place;
  final FindNote? find;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: StatusBox(
        status: correct ? c.correct : c.wrong,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(correct ? FLucideIcons.circleCheck : FLucideIcons.circleX, color: correct ? c.correct : c.wrong),
              const SizedBox(width: 8),
              Text(correct ? 'Well done' : 'Not quite', style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text)),
            ]),
            if (reference != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Icon(FLucideIcons.bookOpen, size: 16, color: c.mutedText),
                const SizedBox(width: 6),
                Flexible(child: Text(reference!, style: type.sm.copyWith(color: c.mutedText))),
              ]),
            ],
            if (place != null || (find != null && !find!.isEmpty)) ...[
              const SizedBox(height: 8),
              HowToFindIt(place: place, find: find),
            ],
            if (explanation != null) ...[
              const SizedBox(height: 8),
              MarkdownBody(
                data: keepUnitsTogether(explanation!),
                // Take colours from our theme, so the text is readable in dark mode.
                styleSheet: explanationStyle(context),
              ),
            ],
            if (further.isNotEmpty) ...[
              const SizedBox(height: 8),
              FurtherLearning(links: further),
            ],
          ],
        ),
      ),
    );
  }
}

/// "How to find it": the author's note, in the order a learner uses it (key
/// words, why here, why not the place it's often mixed up with, what to look
/// up in the index), or without a note the way through the book to [place].
class HowToFindIt extends StatelessWidget {
  const HowToFindIt({super.key, required this.place, this.find});

  /// Where the answer is, or null when the reference can't be read.
  final String? place;
  final FindNote? find;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final f = find == null || find!.isEmpty ? null : find;
    final text = type.sm.copyWith(color: c.text);
    final lines = <Widget>[
      if (f == null && place != null) Text(placePath(place!), style: text),
      if (f != null && f.keys.isNotEmpty)
        Text('Key words: ${f.keys.join(', ')}', style: text.copyWith(fontStyle: FontStyle.italic)),
      if (f?.why != null) Text(keepUnitsTogether('Why ${place == null ? 'here' : placeName(place!)}: ${f!.why}'), style: text),
      if (f?.notHere != null)
        Text(
          keepUnitsTogether('Not ${placeName(f!.notHere!)}${f.notHereWhy == null ? '' : ': ${f.notHereWhy}'}'),
          style: text,
        ),
      if (f?.index != null) Text('In the index: ${f!.index}', style: text),
    ];
    return StatusBox(
      status: c.hint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(FLucideIcons.map, size: 16, color: c.hint),
            const SizedBox(width: 6),
            Flexible(
              child: Text('How to find it', style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text)),
            ),
          ]),
          for (final l in lines) Padding(padding: const EdgeInsets.only(top: 4), child: l),
        ],
      ),
    );
  }
}

/// "Further learning (n)": closed until tapped, then one row per link. A
/// tapped link opens outside the app (only safe https links: [openFurtherLink]).
class FurtherLearning extends ConsumerStatefulWidget {
  const FurtherLearning({super.key, required this.links});

  final List<FurtherLink> links;

  @override
  ConsumerState<FurtherLearning> createState() => _FurtherLearningState();
}

class _FurtherLearningState extends ConsumerState<FurtherLearning> {
  bool _open = false;

  static const _icons = {'video': FLucideIcons.circlePlay, 'website': FLucideIcons.globe};

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FTappable(
          onPress: () => setState(() => _open = !_open),
          semanticsExpanded: _open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(children: [
              // Text colour, not primary: only text and muted are readable on every answer box.
              Icon(FLucideIcons.graduationCap, size: 18, color: c.text),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Further learning (${widget.links.length})',
                  style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text),
                ),
              ),
              Icon(_open ? FLucideIcons.chevronUp : FLucideIcons.chevronDown, size: 18, color: c.text),
            ]),
          ),
        ),
        if (_open)
          for (final link in widget.links) _link(link, c, type),
      ],
    );
  }

  Widget _link(FurtherLink link, AppPalette c, FTypeface type) {
    final site = siteName(link.url);
    return FTappable(
      semanticsLabel: '${link.title}, ${link.type}, $site',
      onPress: () => openFurtherLink(ref.read(linkOpenerProvider), link.url),
      // The label above says it all; the texts below would only repeat it.
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Icon(_icons[link.type] ?? FLucideIcons.externalLink, size: 20, color: c.text),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(link.title, style: type.md.copyWith(color: c.text)),
                  Text(site, style: type.sm.copyWith(color: c.mutedText), overflow: TextOverflow.ellipsis),
                ]),
              ),
              const SizedBox(width: 8),
              Icon(FLucideIcons.externalLink, size: 16, color: c.mutedText),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A ring showing a fraction (0–1) with its percentage in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, required this.colour, this.size = 52});

  final double value;
  final Color colour;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(child: CustomPaint(painter: _RingPainter(value.clamp(0, 1).toDouble(), colour))),
          Text('${(value * 100).round()}%',
              style: context.theme.typography.body.xs.copyWith(fontWeight: FontWeight.w600, color: context.colours.text)),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.colour);

  final double value;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.0;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final arc = rect.deflate(stroke / 2);
    canvas.drawArc(arc, 0, math.pi * 2, false, paint..color = colour.withValues(alpha: 0.2));
    if (value > 0) canvas.drawArc(arc, -math.pi / 2, math.pi * 2 * value, false, paint..color = colour);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.colour != colour;
}

/// A thin bar showing a fraction (0–1).
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, required this.colour, this.height = 6});

  final double value;
  final Color colour;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: corners,
        child: Container(
          height: height,
          color: colour.withValues(alpha: 0.2),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0, 1).toDouble(),
            heightFactor: 1,
            child: ColoredBox(color: colour),
          ),
        ),
      );
}

/// Markdown styles taken from our theme. The Markdown package can't read the
/// app's theme itself, so without this its text is dark even in dark mode.
MarkdownStyleSheet explanationStyle(BuildContext context) {
  final c = context.colours;
  final type = context.theme.typography.body;
  final body = type.md.copyWith(color: c.text, height: 1.45);
  return MarkdownStyleSheet(
    p: body,
    strong: body.copyWith(fontWeight: FontWeight.w700),
    em: body.copyWith(fontStyle: FontStyle.italic),
    listBullet: body,
    a: body.copyWith(color: c.primaryText, decoration: TextDecoration.underline),
    code: body.copyWith(fontFamily: 'Consolas', backgroundColor: c.selected),
    h1: type.xl.copyWith(fontWeight: FontWeight.w700, color: c.text),
    h2: type.lg.copyWith(fontWeight: FontWeight.w700, color: c.text),
    h3: type.md.copyWith(fontWeight: FontWeight.w700, color: c.text),
    blockquote: body.copyWith(color: c.mutedText),
    tableBody: body,
    tableHead: body.copyWith(fontWeight: FontWeight.w700),
  );
}
