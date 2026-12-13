import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_harness.dart';

/// Practise is a verb there, so it says "Practise" (UK English). Home has no
/// Practise button: a bank's card opens its Practise tab.
void main() {
  for (final (screen, path) in [('a bank', '/mcq/bank/bs7671')]) {
    testWidgets('the tab on $screen says Practise', (tester) async {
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
