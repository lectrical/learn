// Makes windows/runner/resources/app_icon.ico from assets/icon/icon.svg, with a picture for
// each size Windows shows (title bar, taskbar, Explorer), so it never has to shrink a big one.
//
// Run from the repo root: dart run tool/windows_icon.dart
// It renders with resvg through npx (Node.js needed). See assets/icon/README.md.
import 'dart:io';
import 'dart:typed_data';

const sizes = [16, 24, 32, 48, 64, 256];
const svg = 'assets/icon/icon.svg';
const ico = 'windows/runner/resources/app_icon.ico';
const resvg = '@resvg/resvg-js-cli@2.6.2-beta.1';

Future<void> main() async {
  final temp = await Directory.systemTemp.createTemp('app_icon');
  try {
    final pictures = <Uint8List>[];
    for (final size in sizes) {
      final png = '${temp.path}${Platform.pathSeparator}$size.png';
      final result = await Process.run('npx', ['-y', resvg, '--fit-width', '$size', svg, png], runInShell: true);
      if (result.exitCode != 0) {
        stderr.writeln('resvg failed for $size px:\n${result.stderr}');
        exit(1);
      }
      pictures.add(File(png).readAsBytesSync());
    }
    File(ico).writeAsBytesSync(icoFrom(sizes, pictures));
    stdout.writeln('Wrote $ico with sizes ${sizes.join(', ')}');
  } finally {
    await temp.delete(recursive: true);
  }
}

/// An .ico file holding one PNG picture per size (Windows Vista and later read PNGs in icons).
Uint8List icoFrom(List<int> sizes, List<Uint8List> pngs) {
  final out = BytesBuilder();
  final header = ByteData(6)
    ..setUint16(0, 0, Endian.little) // reserved
    ..setUint16(2, 1, Endian.little) // 1 means icon
    ..setUint16(4, sizes.length, Endian.little);
  out.add(header.buffer.asUint8List());

  var offset = 6 + 16 * sizes.length;
  for (var i = 0; i < sizes.length; i++) {
    final side = sizes[i] >= 256 ? 0 : sizes[i]; // 0 means 256
    final entry = ByteData(16)
      ..setUint8(0, side) // width
      ..setUint8(1, side) // height
      ..setUint8(2, 0) // no palette
      ..setUint8(3, 0) // reserved
      ..setUint16(4, 1, Endian.little) // colour planes
      ..setUint16(6, 32, Endian.little) // bits per pixel
      ..setUint32(8, pngs[i].length, Endian.little)
      ..setUint32(12, offset, Endian.little);
    out.add(entry.buffer.asUint8List());
    offset += pngs[i].length;
  }
  for (final png in pngs) {
    out.add(png);
  }
  return out.toBytes();
}
