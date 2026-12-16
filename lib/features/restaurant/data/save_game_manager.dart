import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../../core/utilities/json.dart';
import '../../progression/domain/progress_manager.dart';
import '../../settings/domain/game_settings.dart';
import '../../update/domain/update_rule.dart';
import '../domain/game_session.dart';

abstract interface class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class MemoryStore implements KeyValueStore {
  final Map<String, String> data = {};
  @override
  String? read(String key) => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
  @override
  Future<void> delete(String key) async => data.remove(key);
}

class HiveStore implements KeyValueStore {
  HiveStore(this._box);
  final Box<String> _box;
  @override
  String? read(String key) => _box.get(key);
  @override
  Future<void> write(String key, String value) => _box.put(key, value);
  @override
  Future<void> delete(String key) => _box.delete(key);
}

class SavedSession {
  const SavedSession(this.session, this.savedAt);
  final GameSession session;
  final DateTime savedAt;
}

/// Reads and writes the save documents. A damaged one is dropped, never fatal.
class SaveGameManager {
  SaveGameManager(this._store);

  static const version = 1;
  final KeyValueStore _store;

  Future<void> _save(String key, Json body) =>
      _store.write(key, jsonEncode({'version': version, 'savedAt': DateTime.now().millisecondsSinceEpoch, 'body': body}));

  T? _load<T>(String key, T Function(Json body, int savedAt) parse) {
    final raw = _store.read(key);
    if (raw == null) return null;
    try {
      final doc = (jsonDecode(raw) as Map).cast<String, dynamic>();
      if (doc['version'] != version) return null;
      return parse((doc['body'] as Map).cast(), doc['savedAt']);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProgress(PlayerProgress p) => _save('progress', p.toJson());
  PlayerProgress loadProgress() => _load('progress', (b, _) => PlayerProgress.fromJson(b)) ?? PlayerProgress();

  Future<void> saveSettings(GameSettings s) => _save('settings', s.toJson());
  GameSettings loadSettings() => _load('settings', (b, _) => GameSettings.fromJson(b)) ?? const GameSettings();

  Future<void> saveSession(GameSession s) => _save('session', s.toJson());
  SavedSession? loadSession() => _load('session', (b, at) => SavedSession(GameSession.fromJson(b), DateTime.fromMillisecondsSinceEpoch(at)));
  Future<void> clearSession() => _store.delete('session');

  /// The last update rule seen, so going offline does not get around it.
  Future<void> saveUpdateRule(UpdateRule? r) => r == null ? _store.delete('update') : _save('update', r.toJson());
  UpdateRule? loadUpdateRule() => _load<UpdateRule?>('update', (b, _) => UpdateRule.parse(b));

  Future<void> resetAll() async {
    for (final k in const ['progress', 'session']) {
      await _store.delete(k);
    }
  }
}
