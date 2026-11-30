import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/learn/mcq_providers.dart';

void main() {
  test('section pickers list every section, even when titles repeat', () {
    const bank = Bank(
      meta: BankMeta(id: 'b', title: 'B'),
      sections: [
        SectionDef(id: 'p4', title: 'Part 4', children: [SectionDef(id: 'p4-general', title: 'General', file: 'a.yaml')]),
        SectionDef(id: 'p5', title: 'Part 5', children: [SectionDef(id: 'p5-general', title: 'General', file: 'b.yaml')]),
      ],
      questionsBySection: {},
      tests: [],
      folder: 'banks/b',
    );
    final choices = sectionChoices(bank);
    expect(choices.values.toList(), ['p4', 'p4-general', 'p5', 'p5-general']);
    expect(choices.keys.toSet().length, 4);
    expect(choices.keys, contains('General (in Part 4)'));
    expect(choices.keys, contains('General (in Part 5)'));
    expect(sectionChoices(bank, indent: true).keys.first, 'Part 4');
  });
}
