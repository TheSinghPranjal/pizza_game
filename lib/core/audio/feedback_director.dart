import 'package:flutter/services.dart';

import '../../features/restaurant/domain/game_event.dart';
import 'audio_service.dart';

/// Maps engine events to sound and haptics.
class FeedbackDirector {
  FeedbackDirector(this.audio);

  final AudioService audio;
  bool haptics = true;

  void tap() {
    audio.play('tap');
    if (haptics) HapticFeedback.selectionClick();
  }

  void handle(GameEvent e) {
    final (sound, buzz) = switch (e.type) {
      GameEventType.customerArrived => ('bell', 0),
      GameEventType.orderAccepted => ('collect', 1),
      GameEventType.customerServed => (e.value >= .65 ? 'happy' : 'meh', 2),
      GameEventType.customerLeft => ('sad', 1),
      GameEventType.stepDone => ('collect', 1),
      GameEventType.taskReady => ('oven_ready', 1),
      GameEventType.stockCollected => ('collect', 1),
      GameEventType.delivered => ('box', 1),
      GameEventType.doughRolled => ('dough', e.value > 0 ? 1 : 0),
      GameEventType.doughTossed => ('toss', 1),
      GameEventType.doughReady || GameEventType.basePlaced => ('plop', 1),
      GameEventType.sauceSpread => ('stir', 0),
      GameEventType.cheeseSprinkled => ('sprinkle', 0),
      GameEventType.toppingPlaced => ('plop', 0),
      GameEventType.removed => ('tap', 0),
      GameEventType.chopped => ('chop', 1),
      GameEventType.grated => ('grate', 0),
      GameEventType.stirred => ('stir', 0),
      GameEventType.itemAdded => ('plop', 0),
      GameEventType.ovenLoaded || GameEventType.ovenUnloaded => ('oven_open', 1),
      GameEventType.ovenReady => ('oven_ready', 2),
      GameEventType.pizzaCut => ('cutter', 1),
      GameEventType.pizzaBoxed => ('box', 1),
      GameEventType.refused => ('error', 0),
      GameEventType.dayFinished => ('star', 2),
    };
    audio.play(sound);
    if (e.type == GameEventType.customerServed) audio.play('coin', volume: .8);
    if (!haptics || buzz == 0) return;
    buzz == 1 ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact();
  }
}
