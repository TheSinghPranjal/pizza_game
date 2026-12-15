import '../../../core/utilities/json.dart';

enum PersonalityType { patient, hungry, friendly, excitedChild, regular, vip, difficult }

class Personality {
  const Personality(this.type, this.patienceFactor, this.tipFactor, this.strictness);

  factory Personality.fromJson(String name, Json j) => Personality(
    PersonalityType.values.byName(name),
    (j['patienceFactor'] as num).toDouble(),
    (j['tipFactor'] as num).toDouble(),
    (j['strictness'] as num).toDouble(),
  );

  final PersonalityType type;
  final double patienceFactor;
  final double tipFactor;

  /// Above 1, mistakes matter more to this guest.
  final double strictness;
}

class CustomerProfile {
  const CustomerProfile({
    required this.id,
    required this.name,
    required this.personality,
    required this.unlockLevel,
    required this.greeting,
    required this.thanks,
    required this.notQuite,
  });

  final String id;
  final String name;
  final Personality personality;
  final int unlockLevel;
  final String greeting;
  final String thanks;
  final String notQuite;
}
