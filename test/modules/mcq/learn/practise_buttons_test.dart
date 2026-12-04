import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_harness.dart';

/// The buttons that start practice are verbs, so they say "Practise" (UK English).
void main() {
  for (final (screen, path) in [('the multiple-choice home', '/mcq'), ('a bank', '/mcq/bank/bs7671')]) {
    testWidgets('the button on $screen says Practise', (tester) async {
      usePhoneScreen(tester);
      final h = (await tester.runAsync(Harness.create))!;
      await tester.pumpWidget(h.app(path));
      await settle(tester);
      expect(find.text('Practise'), findsOneWidget);
      expect(find.text('Practice'), findsNothing);
      await unmount(tester);
    });
  }
}
