import '../../../core/utilities/json.dart';

/// The oldest version allowed to run, and where to get a newer one.
class UpdateRule {
  const UpdateRule({required this.minVersion, required this.storeUrl});

  /// Reads one platform's entry. Anything unusable gives null: a bad file must never lock players out.
  static UpdateRule? parse(Object? j) {
    if (j is! Map) return null;
    final min = j['minVersion'], url = j['storeUrl'];
    if (min is! String || url is! String || _parts(min) == null) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return UpdateRule(minVersion: min, storeUrl: url);
  }

  final String minVersion;
  final String storeUrl;

  /// True when [version] is older than allowed. An unreadable version is let through.
  bool blocks(String version) {
    final have = _parts(version), need = _parts(minVersion);
    if (have == null || need == null) return false;
    for (var i = 0; i < 3; i++) {
      if (have[i] != need[i]) return have[i] < need[i];
    }
    return false;
  }

  Json toJson() => {'minVersion': minVersion, 'storeUrl': storeUrl};

  /// `1.2`, `1.2.3` and `1.2.3+4` all work; the build number is ignored.
  static List<int>? _parts(String v) {
    final m = RegExp(r'^(\d+)(?:\.(\d+))?(?:\.(\d+))?(?:[+-].*)?$').firstMatch(v.trim());
    return m == null ? null : [for (var i = 1; i <= 3; i++) int.parse(m[i] ?? '0')];
  }
}
