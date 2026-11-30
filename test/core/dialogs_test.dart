import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:lectrical_learn/core/widgets/dialogs.dart';
import 'package:material_ui/material_ui.dart';

/// Home → "Page 2" → a destructive confirm dialog, in Aura Soft.
Future<void> openDialog(WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(
    theme: materialTheme(auraSoft, desktop: true),
    builder: (context, child) => AppTheme(desktop: true, child: child!),
    home: Builder(
      builder: (context) => Center(
        child: GestureDetector(
          onTap: () => Navigator.of(context).push(PageRouteBuilder<void>(
            pageBuilder: (context, _, _) => Center(
              child: GestureDetector(
                onTap: () => confirmDialog(context, title: 'Delete it?', confirm: 'Delete', destructive: true),
                child: const Text('Page 2'),
              ),
            ),
          )),
          child: const Text('Home'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('Home'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Page 2'));
  await tester.pumpAndSettle();
  expect(find.text('Delete it?'), findsOneWidget);
}

void main() {
  testWidgets('a destructive button is solid red with readable text', (tester) async {
    await openDialog(tester);
    final label = tester.widget<Text>(find.text('Delete'));
    expect(label.style?.color, auraSoft.onStatus);
    final fill = find.ancestor(
      of: find.text('Delete'),
      matching: find.byWidgetPredicate(
        (w) => w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == auraSoft.wrong,
      ),
    );
    expect(fill, findsOneWidget);
  });

  testWidgets('pressing Enter twice confirms once and keeps the page behind', (tester) async {
    await openDialog(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Delete it?'), findsNothing);
    expect(find.text('Page 2'), findsOneWidget);
  });

  testWidgets('holding Enter confirms once and keeps the page behind', (tester) async {
    await openDialog(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Delete it?'), findsNothing);
    expect(find.text('Page 2'), findsOneWidget);
  });
}
