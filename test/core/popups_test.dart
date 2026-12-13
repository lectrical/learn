import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/core/widgets/dialogs.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/app_harness.dart';
import '../modules/mcq/learn/mock_flow_test.dart' show startMock;

const message = 'Updated: Electrical sample bank';

/// The real app on a phone-sized screen with the launch "banks updated" toast.
Future<void> showLaunchToast(WidgetTester tester) async {
  usePhoneScreen(tester);
  SharedPreferences.setMockInitialValues({});
  final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
  await tester.pumpWidget(ProviderScope(overrides: [settingsProvider.overrideWithValue(settings)], child: const LectricalApp()));
  await tester.pumpAndSettle();
  showAppToast(message);
  await tester.pumpAndSettle();
  expect(find.text(message), findsOneWidget);
}

void main() {
  testWidgets('a toast goes away on its own', (tester) async {
    await showLaunchToast(tester);
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
  });

  testWidgets('tapping a toast closes it instead of keeping it on screen', (tester) async {
    await showLaunchToast(tester);
    await tester.tap(find.text(message));
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
  });

  testWidgets('a toast has a close button', (tester) async {
    await showLaunchToast(tester);
    await tester.tap(find.bySemanticsLabel('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
  });

  group('dialogs', () {
    Future<void> openDialog(WidgetTester tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(MaterialApp(
        theme: materialTheme(auraDark, desktop: false),
        builder: (context, child) => AppTheme(child: child!),
        home: Builder(
          builder: (context) => Center(
            child: GestureDetector(
              onTap: () => confirmDialog(context, title: 'Delete it?', confirm: 'Delete', destructive: true),
              child: const Text('Open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Delete it?'), findsOneWidget);
    }

    testWidgets('close when you tap outside them', (tester) async {
      await openDialog(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Delete it?'), findsNothing);
    });

    testWidgets("close with the phone's back gesture", (tester) async {
      await openDialog(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Delete it?'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });

  group('sheets (the mock test question grid)', () {
    Future<void> openGrid(WidgetTester tester) async {
      usePhoneScreen(tester);
      final h = (await tester.runAsync(Harness.create))!;
      final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22']));
      await tester.pumpWidget(h.app('/mcq/session/$id'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('All questions'));
      await settle(tester);
      expect(find.text('Questions'), findsOneWidget);
    }

    testWidgets('close when swiped down', (tester) async {
      await openGrid(tester);
      await tester.drag(find.text('Questions'), const Offset(0, 500));
      await settle(tester);
      expect(find.text('Questions'), findsNothing);
      await unmount(tester);
    });

    testWidgets('close when you tap outside them', (tester) async {
      await openGrid(tester);
      await tester.tapAt(const Offset(195, 200));
      await settle(tester);
      expect(find.text('Questions'), findsNothing);
      await unmount(tester);
    });

    testWidgets("close with the phone's back gesture", (tester) async {
      await openGrid(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('Questions'), findsNothing);
      expect(find.text('1 of 2'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('the practice options', () {
    Future<void> openOptions(WidgetTester tester) async {
      usePhoneScreen(tester);
      final h = (await tester.runAsync(Harness.create))!;
      await tester.pumpWidget(h.app('/mcq/bank/bs7671/practice'));
      await settle(tester);
      await tester.tap(find.byKey(const Key('practice-options')));
      await settle(tester);
      expect(find.text('How many'), findsOneWidget);
    }

    testWidgets('close when swiped down', (tester) async {
      await openOptions(tester);
      await tester.drag(find.text('How many'), const Offset(0, 500));
      await settle(tester);
      expect(find.text('How many'), findsNothing);
      await unmount(tester);
    });

    testWidgets('close when you tap outside them', (tester) async {
      await openOptions(tester);
      await tester.tapAt(const Offset(195, 100));
      await settle(tester);
      expect(find.text('How many'), findsNothing);
      await unmount(tester);
    });

    testWidgets("close with the phone's back gesture", (tester) async {
      await openOptions(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('How many'), findsNothing);
      expect(find.text('Practise'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('make your own mock', () {
    Future<void> openSheet(WidgetTester tester) async {
      usePhoneScreen(tester);
      final h = (await tester.runAsync(Harness.create))!;
      await tester.pumpWidget(h.app('/mcq/bank/bs7671/mock'));
      await settle(tester);
      await tapVisible(tester, find.text('Make your own'));
      await settle(tester);
      expect(find.text('Start custom mock'), findsOneWidget);
    }

    testWidgets('closes when swiped down', (tester) async {
      await openSheet(tester);
      await tester.drag(find.text('Your own mock'), const Offset(0, 600));
      await settle(tester);
      expect(find.text('Start custom mock'), findsNothing);
      await unmount(tester);
    });

    testWidgets('closes when you tap outside it', (tester) async {
      await openSheet(tester);
      await tester.tapAt(const Offset(195, 60));
      await settle(tester);
      expect(find.text('Start custom mock'), findsNothing);
      await unmount(tester);
    });

    testWidgets("closes with the phone's back gesture", (tester) async {
      await openSheet(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('Start custom mock'), findsNothing);
      expect(find.text('Make your own'), findsOneWidget);
      await unmount(tester);
    });
  });

  for (final (name, offset) in [('down', Offset(0, 300)), ('left', Offset(-300, 0)), ('right', Offset(300, 0))]) {
    testWidgets('a toast can be swiped away $name', (tester) async {
      await showLaunchToast(tester);
      await tester.drag(find.text(message), offset);
      await tester.pumpAndSettle();
      expect(find.text(message), findsNothing);
    });
  }
}
