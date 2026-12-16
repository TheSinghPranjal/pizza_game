import '../../../core/utilities/json.dart';

/// Day or night colours. [auto] follows the device.
enum Look {
  auto,
  light,
  dark;

  Look get next => values[(index + 1) % values.length];
}

class GameSettings {
  const GameSettings({this.sound = true, this.music = true, this.haptics = true, this.hints = true, this.look = Look.auto});

  factory GameSettings.fromJson(Json j) => GameSettings(
    sound: j['sound'] ?? true,
    music: j['music'] ?? true,
    haptics: j['haptics'] ?? true,
    hints: j['hints'] ?? true,
    look: Look.values.asNameMap()[j['look']] ?? Look.auto,
  );

  final bool sound;
  final bool music;
  final bool haptics;
  final bool hints;
  final Look look;

  GameSettings copyWith({bool? sound, bool? music, bool? haptics, bool? hints, Look? look}) => GameSettings(
    sound: sound ?? this.sound,
    music: music ?? this.music,
    haptics: haptics ?? this.haptics,
    hints: hints ?? this.hints,
    look: look ?? this.look,
  );

  Json toJson() => {'sound': sound, 'music': music, 'haptics': haptics, 'hints': hints, 'look': look.name};
}
