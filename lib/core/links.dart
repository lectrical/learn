import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens an address outside the app. Returns false if nothing could open it.
typedef LinkOpener = Future<bool> Function(Uri uri);

/// Opens links in the YouTube app or the browser. Tests replace it.
final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Opens a further learning link from a bank. Only safe https links are
/// opened ([isSafeLink]); a link that can't be opened is ignored quietly.
Future<void> openFurtherLink(LinkOpener open, String url) async {
  if (!isSafeLink(url)) return;
  try {
    await open(Uri.parse(url.trim()));
  } catch (_) {
    // No browser or app could take it: nothing to do.
  }
}

/// The website's name for showing beside a link, e.g. `youtube.com`.
String siteName(String url) {
  final host = Uri.tryParse(url.trim())?.host ?? '';
  return host.startsWith('www.') ? host.substring(4) : host;
}
