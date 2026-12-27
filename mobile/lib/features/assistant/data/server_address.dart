/// The address of the assistant service, checked.
///
/// The service is reached over **HTTPS**, whatever its host: a document is never
/// sent in the clear. The only plain HTTP accepted is to this phone itself
/// (`localhost` or `127.0.0.1`), for a developer's own test; Android does not
/// allow clear traffic to anything else, and the app does not ask it to.
///
/// An address typed without its scheme (`doxora.onrender.com`) is taken as HTTPS.
Uri? parseServerAddress(String input) {
  var text = input.trim();
  if (text.isEmpty) return null;
  if (!text.contains('://')) {
    final host = text.split(RegExp(r'[:/]')).first;
    text = '${_isLoopback(host) ? 'http' : 'https'}://$text';
  }
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme == 'https' || (scheme == 'http' && _isLoopback(uri.host))) {
    return _withoutTrailingSlash(uri);
  }
  return null;
}

Uri _withoutTrailingSlash(Uri uri) {
  var path = uri.path;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: path,
  );
}

bool _isLoopback(String host) {
  final h = host.toLowerCase();
  return h == 'localhost' || h == '127.0.0.1';
}

/// Whether [address] is an address of this phone's own network or loopback: one
/// that a delivered app must not point at, because it cannot work anywhere else.
bool isPrivateHost(String host) {
  final h = host.toLowerCase();
  if (h == 'localhost' || h.endsWith('.local')) return true;
  final parts = h.split('.');
  if (parts.length != 4) return false;
  final n = [for (final p in parts) int.tryParse(p)];
  if (n.any((v) => v == null || v < 0 || v > 255)) return false;
  final a = n[0]!;
  final b = n[1]!;
  return a == 10 ||
      a == 127 ||
      (a == 172 && b >= 16 && b <= 31) ||
      (a == 192 && b == 168) ||
      (a == 169 && b == 254);
}
