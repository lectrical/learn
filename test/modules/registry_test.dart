import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app.dart';
import 'package:lectrical_learn/modules/registry.dart';

void main() {
  test('MCQ module registered and available on this platform', () {
    expect(modules.map((m) => m.id), contains('mcq'));
    expect(availableModules().map((m) => m.id), contains('mcq'));
  });

  testWidgets('home shows a tile for each available module', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LectricalApp()));
    await tester.pumpAndSettle();
    expect(find.text('Multiple choice'), findsOneWidget);
  });
}
