import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../domain/update_rule.dart';

/// Where the published rules live. Empty switches the whole check off.
const updateConfigUrl = String.fromEnvironment('UPDATE_CONFIG_URL');

abstract interface class UpdateSource {
  /// This platform's current rule, or null when there is none. Throws when it cannot be reached.
  Future<UpdateRule?> fetch();
  Future<String> installedVersion();
}

/// A small JSON file: {"android": {"minVersion": "1.2.0", "storeUrl": "https://..."}, "ios": {...}}
/// The request carries nothing about the player.
class WebUpdateSource implements UpdateSource {
  const WebUpdateSource(this.url);
  final String url;

  @override
  Future<UpdateRule?> fetch() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      return await _read(client).timeout(const Duration(seconds: 10));
    } finally {
      client.close(force: true);
    }
  }

  Future<UpdateRule?> _read(HttpClient client) async {
    final response = await (await client.getUrl(Uri.parse(url))).close();
    if (response.statusCode != HttpStatus.ok) throw HttpException('Status ${response.statusCode}');
    final doc = jsonDecode(await response.transform(utf8.decoder).join());
    if (doc is! Map) throw const FormatException('Expected an object');
    return UpdateRule.parse(doc[defaultTargetPlatform.name.toLowerCase()]);
  }

  @override
  Future<String> installedVersion() async => (await PackageInfo.fromPlatform()).version;
}
