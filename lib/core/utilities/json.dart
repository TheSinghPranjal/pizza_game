typedef Json = Map<String, dynamic>;

List<T> listOf<T>(Object? raw, T Function(Json) parse) => [for (final e in (raw as List? ?? const [])) parse((e as Map).cast<String, dynamic>())];

Map<String, int> intMap(Object? raw) => {for (final e in ((raw as Map?) ?? const {}).entries) e.key as String: (e.value as num).toInt()};
