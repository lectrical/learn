import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/modules/mcq/learn/bank_page.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_harness.dart';

Future<void> open(WidgetTester tester, String path) async {
  usePhoneScreen(tester);
  final h = (await tester.runAsync(Harness.create))!;
  await tester.pumpWidget(h.app(path));
  await settle(tester);
}

void main() {
  testWidgets('a bank opens on the Practise tab', (tester) async {
    await open(tester, '/mcq/bank/bs7671');
    expect(find.byKey(const Key('start-practice')), findsOneWidget);
    expect(tester.getSemantics(find.text('Practise')), isSemantics(isSelected: true));
    expect(tester.getSemantics(find.text('Mock test')), isSemantics(isSelected: false));
    expect(find.text('Make your own'), findsNothing);
    await unmount(tester);
  });

  testWidgets('/mock opens the Mock test tab', (tester) async {
    await open(tester, '/mcq/bank/bs7671/mock');
    expect(find.text('Make your own'), findsOneWidget);
    expect(tester.getSemantics(find.text('Mock test')), isSemantics(isSelected: true));
    await unmount(tester);
  });

  testWidgets('/practice opens the Practise tab', (tester) async {
    await open(tester, '/mcq/bank/bs7671/practice');
    expect(find.byKey(const Key('start-practice')), findsOneWidget);
    expect(find.byType(BankPage), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('tapping Mock test switches tabs on the same page', (tester) async {
    await open(tester, '/mcq/bank/bs7671');
    await tester.tap(find.text('Mock test'));
    await settle(tester);
    expect(find.text('Make your own'), findsOneWidget);
    expect(find.byType(BankPage), findsOneWidget);
    expect(tester.getSemantics(find.text('Mock test')), isSemantics(isSelected: true));
    await unmount(tester);
  });

  testWidgets('the bank page no longer lists the learning outcomes', (tester) async {
    await open(tester, '/mcq/bank/bs7671');
    // Each outcome row had a play icon.
    expect(find.byIcon(FLucideIcons.play), findsNothing);
    await unmount(tester);
  });

  testWidgets('the page is titled with the bank', (tester) async {
    await open(tester, '/mcq/bank/bs7671');
    final bank = (await tester.runAsync(Harness.create))!.banks.single;
    expect(find.text(bank.meta.title), findsWidgets);
    await unmount(tester);
  });

  testWidgets('a missing bank says so', (tester) async {
    await open(tester, '/mcq/bank/nope');
    expect(find.text('This bank is not available.'), findsOneWidget);
    await unmount(tester);
  });
}
