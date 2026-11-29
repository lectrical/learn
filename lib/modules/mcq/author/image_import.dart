import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

const _maxBytes = 1024 * 1024;
const _maxSide = 1600;
const _supported = {'.png', '.jpg', '.jpeg', '.webp'};

/// Copies an image into a bank's `images/` folder and returns its path
/// relative to the bank (e.g. `images/zs-table.png`).
///
/// Images over 1 MB, or over 1600 px on the long side, are re-saved as JPG
/// (quality 85, long side 1600 px) so banks stay small to download.
Future<String> importImage(String bankFolderPath, String sourcePath) async {
  final ext = p.extension(sourcePath).toLowerCase();
  if (!_supported.contains(ext)) throw const FormatException('Image must be PNG, JPG or WebP');
  final source = File(sourcePath);
  final bytes = await source.readAsBytes();
  final imagesDir = Directory(p.join(bankFolderPath, 'images'));
  await imagesDir.create(recursive: true);
  final taken = {for (final f in imagesDir.listSync().whereType<File>()) p.basenameWithoutExtension(f.path)};
  final name = slugify(p.basenameWithoutExtension(sourcePath), taken);

  var outBytes = bytes;
  var outExt = ext == '.jpeg' ? '.jpg' : ext;
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Image must be PNG, JPG or WebP');
  final longSide = decoded.width > decoded.height ? decoded.width : decoded.height;
  if (bytes.length > _maxBytes || longSide > _maxSide) {
    final resized = longSide > _maxSide
        ? img.copyResize(
            decoded,
            width: decoded.width >= decoded.height ? _maxSide : null,
            height: decoded.height > decoded.width ? _maxSide : null,
            interpolation: img.Interpolation.average,
          )
        : decoded;
    // Lower the quality first, then the size, until it fits in 1 MB.
    var current = resized;
    var quality = 85;
    outBytes = img.encodeJpg(current, quality: quality);
    while (outBytes.length > _maxBytes) {
      if (quality > 55) {
        quality -= 10;
      } else {
        current = img.copyResize(current, width: (current.width * 0.8).round(), interpolation: img.Interpolation.average);
      }
      outBytes = img.encodeJpg(current, quality: quality);
    }
    outExt = '.jpg';
  }
  await File(p.join(imagesDir.path, '$name$outExt')).writeAsBytes(outBytes);
  return 'images/$name$outExt';
}
