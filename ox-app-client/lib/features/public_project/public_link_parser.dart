/// Extrai o token público assinado (`projectId.sig`) de deep links ou URLs HTTPS.
///
/// Suporta:
/// - `oxfield://project/<token>`
/// - `https://host/p/<token>` ou `https://host/<locale>/p/<token>`
/// - `https://host/project/<token>`
String? parsePublicProjectTokenFromUri(Uri uri) {
  // oxfield://project/<token>
  if (uri.scheme == 'oxfield' && uri.host == 'project') {
    final segments =
        uri.pathSegments.where((s) => s.isNotEmpty).toList(growable: false);
    if (segments.isEmpty) return null;
    return Uri.decodeComponent(segments.last);
  }

  if (uri.scheme == 'https' || uri.scheme == 'http') {
    final segments =
        uri.pathSegments.where((s) => s.isNotEmpty).toList(growable: false);
    for (var i = 0; i < segments.length - 1; i++) {
      final seg = segments[i];
      if (seg == 'p' || seg == 'project') {
        return Uri.decodeComponent(segments[i + 1]);
      }
    }
  }

  return null;
}
