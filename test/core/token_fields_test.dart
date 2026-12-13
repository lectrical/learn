// The boxes where a GitHub token is typed: hidden, never learned by the
// keyboard, and nothing unsafe is saved.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

const phoneLabel = 'Access token (only for a private repo)';
const publishLabel = 'GitHub access token';
const goodToken = 'github_pat_11ABCDEFG0123456789_abcdefghijklmnopqrstuvwxyz';

Finder field(String label) => find.ancestor(of: find.text(label), matching: find.byType(FTextField));

void expectLockedDown(WidgetTester tester, String label) {
  final f = tester.widget<FTextField>(field(label));
  expect(f.obscureText, isTrue, reason: 'hidden as you type');
  expect(f.autocorrect, isFalse);
  expect(f.enableSuggestions, isFalse);
  expect(f.enableIMEPersonalizedLearning, isFalse, reason: 'the keyboard must not learn it');
  expect(f.autofillHints, anyOf(isNull, isEmpty));
}

void main() {
  testWidgets('the phone token box is hidden and never learned by the keyboard', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    await tester.scrollUntilVisible(field(phoneLabel), 200, scrollable: find.byType(Scrollable).first);
    expectLockedDown(tester, phoneLabel);
    await unmount(tester);
  });

  testWidgets('the phone refuses something that is not a token, and keeps nothing', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    await tester.scrollUntilVisible(field(phoneLabel), 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(field(phoneLabel), 'my password');
    await tapVisible(tester, find.text('Update banks'));
    await settle(tester);
    expect(find.textContaining("doesn't look like a GitHub access token"), findsOneWidget);
    expect(await tester.runAsync(() => h.settings.readToken(TokenKind.phoneRead)), isNull);
    await unmount(tester);
  });

  testWidgets('the phone refuses a repo that is not owner/name', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    final repo = find.ancestor(of: find.text('GitHub repo (owner/name)'), matching: find.byType(FTextField));
    await tester.scrollUntilVisible(repo, 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(repo, 'https://$goodToken@evil.example/x');
    await tapVisible(tester, find.text('Update banks'));
    await settle(tester);
    expect(find.textContaining('owner/name'), findsWidgets);
    expect(h.settings.banksRepo, 'lectrical/question-banks');
    await unmount(tester);
  });

  testWidgets('the publishing token box is hidden and never learned by the keyboard', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/author/publishing'));
    await settle(tester);
    expectLockedDown(tester, publishLabel);
    await unmount(tester);
  });

  testWidgets('publishing settings refuse a token inside the address, and save nothing', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = (await tester.runAsync(Harness.create))!;
    final before = h.settings.publishRepoUrl;
    await tester.pumpWidget(h.app('/mcq/author/publishing'));
    await settle(tester);
    await tester.enterText(field('Banks repo URL'), 'https://$goodToken@github.com/lectrical/question-banks.git');
    await tester.enterText(field(publishLabel), 'not a token');
    // Save is at the bottom of the page, below the groups of settings.
    await tester.scrollUntilVisible(
      find.text('Save'),
      300,
      scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
    );
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.textContaining("Don't put a token or password in the address"), findsOneWidget);
    expect(h.settings.publishRepoUrl, before);
    expect(await tester.runAsync(() => h.settings.readToken(TokenKind.publish)), isNull);
    await unmount(tester);
  });
}
