import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/links.dart';

void main() {
  test('a safe link is passed to the opener', () async {
    final opened = <Uri>[];
    await openFurtherLink((uri) async {
      opened.add(uri);
      return true;
    }, 'https://www.youtube.com/watch?v=abc123');
    expect(opened, [Uri.parse('https://www.youtube.com/watch?v=abc123')]);
  });

  test('an unsafe link is never opened', () async {
    final opened = <Uri>[];
    for (final bad in [
      'http://a.com',
      'javascript:alert(1)',
      'https://user:pass@a.com',
      'file:///c:/x',
      'intent://a.com#Intent;end',
      '',
    ]) {
      await openFurtherLink((uri) async {
        opened.add(uri);
        return true;
      }, bad);
    }
    expect(opened, isEmpty);
  });

  test('an opener that fails or throws is ignored quietly', () async {
    await openFurtherLink((uri) async => false, 'https://a.com');
    await openFurtherLink((uri) async => throw Exception('no browser'), 'https://a.com');
  });

  test('siteName is the host without www', () {
    expect(siteName('https://www.youtube.com/watch?v=x'), 'youtube.com');
    expect(siteName('https://electrical.theiet.org/wiring-matters/'), 'electrical.theiet.org');
    expect(siteName('not a link'), '');
  });
}
