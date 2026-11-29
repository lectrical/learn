import 'package:bank_format/bank_format.dart';
import 'package:material_ui/material_ui.dart';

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
    final scheme = Theme.of(context).colorScheme;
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
        SegmentedButton<PreviewMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: PreviewMode.before, label: Text('Before')),
            ButtonSegment(value: PreviewMode.correct, label: Text('Correct')),
            ButtonSegment(value: PreviewMode.wrong, label: Text('Wrong')),
          ],
          selected: {_mode},
          onSelectionChanged: (v) => setState(() => _mode = v.first),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FittedBox(
            alignment: Alignment.topCenter,
            child: Container(
              width: 390,
              height: 780,
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border.all(color: scheme.outline, width: 8),
                borderRadius: BorderRadius.circular(36),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                children: [
                  Text(q.question.isEmpty ? '(question text)' : q.question, style: Theme.of(context).textTheme.titleLarge),
                  QuestionImage(path: q.image, bankFolderPath: widget.bankFolderPath),
                  const SizedBox(height: 12),
                  for (var i = 0; i < q.answers.length; i++)
                    AnswerCard(letter: String.fromCharCode(65 + i), text: q.answers[i].text, state: stateFor(i)),
                  if (chosen == null && q.hint != null) HintPanel(hint: q.hint!),
                  if (chosen != null)
                    ExplanationPanel(correct: q.answers[chosen].correct, explanation: q.explanation, reference: q.reference),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
