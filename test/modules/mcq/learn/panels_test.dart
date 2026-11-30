import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/panels.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('progress bar fills the given share of its width, full height', (tester) async {
    const colour = Color(0xFF0A7F5C);
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: SizedBox(width: 200, child: ProgressBar(value: 0.5, colour: colour))),
    ));
    final fill = find.byWidgetPredicate((w) => w is ColoredBox && w.color == colour);
    expect(tester.getSize(fill), const Size(100, 6));
  });
}
