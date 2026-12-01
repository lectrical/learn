/// Checks that keep GitHub access tokens from leaking.
///
/// Tokens live only in the platform's secure storage (see settings.dart).
/// These checks make sure a token is only ever handed to GitHub, over https,
/// and never ends up in a URL, a file, git's arguments or anything shown on
/// screen.
library;

final _classicToken = RegExp(r'^(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{36,251}$');
final _fineGrainedToken = RegExp(r'^github_pat_[A-Za-z0-9_]{22,251}$');

/// Whether [value] looks like a GitHub access token: a known prefix followed
/// by letters, digits and underscores only. Anything else (spaces, quotes,
/// `&`, `%`, new lines) is refused, so a token can never be read as a command
/// by a shell.
bool isGitHubToken(String value) => _classicToken.hasMatch(value) || _fineGrainedToken.hasMatch(value);

final _anyToken = RegExp(r'(gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})');
final _urlCredentials = RegExp(r'([a-zA-Z][a-zA-Z0-9+.-]*://)[^/\s@]+@');

/// [text] with [token], anything shaped like a GitHub token, and any
/// user name or password inside a URL replaced by `***`. Use on anything
/// from git or GitHub before it is shown or kept.
String redactSecrets(String text, {String? token}) {
  var out = text;
  if (token != null && token.isNotEmpty) out = out.replaceAll(token, '***');
  out = out.replaceAll(_anyToken, '***');
  return out.replaceAllMapped(_urlCredentials, (m) => '${m[1]}***@');
}

final _owner = RegExp(r'^[A-Za-z0-9-]{1,39}$');
final _repoName = RegExp(r'^[A-Za-z0-9._-]{1,100}$');

/// Whether [slug] is a GitHub `owner/name`, with nothing else in it.
bool isSafeRepoSlug(String slug) {
  final parts = slug.split('/');
  if (parts.length != 2) return false;
  final (owner, name) = (parts[0], parts[1]);
  return _owner.hasMatch(owner) && _repoName.hasMatch(name) && !name.contains('..') && name != '.';
}

final _branchChars = RegExp(r'^[A-Za-z0-9._/-]+$');

/// Whether [branch] is a plain branch name. It can never start with `-`, so
/// git can never read it as an option.
bool isSafeBranch(String branch) =>
    _branchChars.hasMatch(branch) &&
    !branch.startsWith('-') &&
    !branch.startsWith('/') &&
    !branch.endsWith('/') &&
    !branch.endsWith('.') &&
    !branch.endsWith('.lock') &&
    !branch.contains('..') &&
    !branch.contains('//');

/// Whether [url] is a GitHub repo address that is safe to send a token to:
/// `https://github.com/owner/name(.git)`, with no user name, password,
/// port, query or anything else.
bool isSafeGitHubRemote(String url) {
  if (url.contains('@') || url.trim() != url) return false;
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host != 'github.com') return false;
  if (uri.userInfo.isNotEmpty || uri.hasPort || uri.hasQuery || uri.hasFragment) return false;
  final segments = uri.pathSegments;
  if (segments.length != 2) return false;
  final name = segments[1].endsWith('.git') ? segments[1].substring(0, segments[1].length - 4) : segments[1];
  return isSafeRepoSlug('${segments[0]}/$name');
}

/// Whether [url] has a user name, password or token inside it.
bool hasCredentials(String url) =>
    url.contains('@') || _anyToken.hasMatch(url) || (Uri.tryParse(url)?.userInfo.isNotEmpty ?? false);

const credentialsInUrlMessage =
    "Don't put a token or password in the address. Paste the token in the access token box instead.";

/// Why [url] can't be used as the publishing repo, or null when it can.
String? publishUrlProblem(String url) {
  if (hasCredentials(url)) return credentialsInUrlMessage;
  if (!isSafeGitHubRemote(url)) return 'Use the repo’s address, like https://github.com/owner/question-banks.git';
  return null;
}
