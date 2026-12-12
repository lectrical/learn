import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/palette.dart';
import 'package:lectrical_learn/core/widgets/area_box.dart';

import 'author_tags_screen_test.dart' show authorTest, pump, tap, wait;

List<AreaBox> boxes(WidgetTester tester) => tester.widgetList<AreaBox>(find.byType(AreaBox)).toList();

List<(Area, String?)> groups(WidgetTester tester) => [for (final b in boxes(tester)) (b.area, b.title)];

void main() {
  authorTest('bank settings is split into coloured groups', (tester) async {
    await pump(tester, '/mcq/author/bank/bs7671');
    expect(groups(tester), [
      (Area.violet, 'Bank details'),
      (Area.coral, 'Section shares'),
      (Area.slate, 'Topics and skills'),
      (Area.pink, 'Book outline'),
      (Area.violet, 'Guide'),
    ]);
  });

  authorTest('publishing settings is split into coloured groups', (tester) async {
    await pump(tester, '/mcq/author/publishing');
    await wait(tester);
    expect(groups(tester), [
      (Area.violet, 'Banks repository'),
      (Area.coral, 'Checked regulations'),
      (Area.pink, 'Commit author'),
      (Area.slate, 'VS Code'),
    ]);
  });

  authorTest('publish keeps the changes apart from the sending', (tester) async {
    await pump(tester, '/mcq/author/publish');
    await wait(tester);
    expect(groups(tester), [(Area.violet, 'Changes'), (Area.slate, 'Send')]);
  });

  authorTest('neighbouring mock test papers never share a colour', (tester) async {
    await pump(tester, '/mcq/author/tests/bs7671');
    await wait(tester);
    for (var i = 0; i < 5; i++) {
      await tap(tester, find.text('New paper'));
    }
    final areas = [for (final b in boxes(tester)) b.area];
    expect(areas.length, greaterThanOrEqualTo(5));
    for (var i = 1; i < areas.length; i++) {
      expect(areas[i], isNot(areas[i - 1]), reason: 'papers $i and ${i + 1}');
    }
  });
}
