import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// The picture sizes in a Windows .ico file, read from its directory.
List<int> icoSizes(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final count = data.getUint16(4, Endian.little);
  return [
    for (var i = 0; i < count; i++)
      // A width of 0 means 256.
      bytes[6 + i * 16] == 0 ? 256 : bytes[6 + i * 16],
  ];
}

void main() {
  test('the Windows icon has a picture for each size Windows shows', () {
    final bytes = File('windows/runner/resources/app_icon.ico').readAsBytesSync();
    final data = ByteData.sublistView(bytes);
    expect(data.getUint16(0, Endian.little), 0, reason: 'reserved');
    expect(data.getUint16(2, Endian.little), 1, reason: 'type 1 is an icon');
    expect(icoSizes(bytes), containsAll([16, 24, 32, 48, 256]));
  });
}
