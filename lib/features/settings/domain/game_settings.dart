import '../../../core/utilities/json.dart';

class GameSettings {
  const GameSettings({this.sound = true, this.music = true, this.haptics = true, this.hints = true});

  factory GameSettings.fromJson(Json j) =>
      GameSettings(sound: j['sound'] ?? true, music: j['music'] ?? true, haptics: j['haptics'] ?? true, hints: j['hints'] ?? true);

  final bool sound;
  final bool music;
  final bool haptics;
  final bool hints;

  GameSettings copyWith({bool? sound, bool? music, bool? haptics, bool? hints}) =>
      GameSettings(sound: sound ?? this.sound, music: music ?? this.music, haptics: haptics ?? this.haptics, hints: hints ?? this.hints);

  Json toJson() => {'sound': sound, 'music': music, 'haptics': haptics, 'hints': hints};
}
