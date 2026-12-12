import 'package:bank_format/bank_format.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';

import '../learn/widgets/answer_card.dart';
import '../learn/widgets/panels.dart';
import '../learn/widgets/question_image.dart';

enum PreviewMode { before, correct, wrong }

/// How a question looks to a learner in practice mode, drawn with the same
/// widgets the phone uses, in a phone-sized frame.
class PhonePreview extends StatefulWidget {
  const PhonePreview({super.key, required this.question, required this.bankFolderPath});

  final Question question;
  final String bankFolderPath;

  @override
  State<PhonePreview> createState() => _PhonePreviewState();
}

class _PhonePreviewState extends State<PhonePreview> {
  PreviewMode _mode = PreviewMode.before;

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final c = context.colours;
    final correct = q.answers.indexWhere((a) => a.correct);
    final wrong = q.answers.indexWhere((a) => !a.correct);
    final chosen = switch (_mode) {
      PreviewMode.before => null,
      PreviewMode.correct => correct < 0 ? null : correct,
      PreviewMode.wrong => wrong < 0 ? null : wrong,
    };
    AnswerState stateFor(int i) {
      if (chosen == null) return AnswerState.idle;
      if (i == chosen) return q.answers[i].correct ? AnswerState.correct : AnswerState.wrong;
      if (q.answers[i].correct) return AnswerState.revealedCorrect;
      return AnswerState.idle;
    }

    return Column(
      children: [
        Wrap(spacing: 6, children: [
          for (final (m, name) in const [
            (PreviewMode.before, 'Before'),
            (PreviewMode.correct, 'Correct'),
            (PreviewMode.wrong, 'Wrong'),
          ])
            ChoicePill(label: name, selected: _mode == m, onPress: () => setState(() => _mode = m)),
        ]),
        const SizedBox(height: 8),
        Expanded(
          child: FittedBox(
            alignment: Alignment.topCenter,
            child: Container(
              width: 390,
              height: 780,
              decoration: BoxDecoration(
                color: c.background,
                border: Border.all(color: c.border, width: 8),
                borderRadius: BorderRadius.circular(36),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                children: [
                  Text(
                    q.question.isEmpty ? '(question text)' : q.question,
                    style: context.theme.typography.body.xl.copyWith(fontWeight: FontWeight.w600, color: c.text),
                  ),
                  QuestionImage(path: q.image, bankFolderPath: widget.bankFolderPath),
                  const SizedBox(height: 12),
                  for (var i = 0; i < q.answers.length; i++)
                    AnswerCard(letter: String.fromCharCode(65 + i), text: q.answers[i].text, state: stateFor(i)),
                  if (chosen == null && q.hint != null) HintPanel(steps: [q.hint!]),
                  if (chosen != null)
                    ExplanationPanel(
                      correct: q.answers[chosen].correct,
                      explanation: q.explanation,
                      reference: q.reference,
                      further: q.further,
                      place: placeOfQuestion(q)?.deepest,
                      find: q.find,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
