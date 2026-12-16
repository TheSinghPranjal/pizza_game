import 'package:flutter/services.dart';

import '../../features/restaurant/domain/game_event.dart';
import 'audio_service.dart';

/// Maps engine events to sound and haptics.
class FeedbackDirector {
  FeedbackDirector(this.audio);

  final AudioService audio;
  bool haptics = true;

  /// Light ticks while the hand keeps moving, spaced out so they never become a buzz.
  static const _tickGapMs = 120;
  int _lastTick = 0;

  void tap() {
    audio.play('tap');
    if (haptics) HapticFeedback.selectionClick();
  }

  /// Something nice was bought.
  void reward() {
    audio.play('star');
    if (haptics) HapticFeedback.mediumImpact();
  }

  void _tick() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastTick < _tickGapMs) return;
    _lastTick = now;
    HapticFeedback.selectionClick();
  }

  void handle(GameEvent e) {
    // Buzz: 0 none, 1 light, 2 medium, 3 a tick for food being handled.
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
      GameEventType.sauceSpread => ('stir', 3),
      GameEventType.cheeseSprinkled => ('sprinkle', 3),
      GameEventType.toppingPlaced => ('plop', 3),
      GameEventType.removed => ('tap', 3),
      GameEventType.chopped => ('chop', 1),
      GameEventType.grated => ('grate', 3),
      GameEventType.stirred => ('stir', 3),
      GameEventType.itemAdded => ('plop', 3),
      GameEventType.ovenLoaded || GameEventType.ovenUnloaded => ('oven_open', 1),
      GameEventType.ovenReady => ('oven_ready', 2),
      GameEventType.pizzaCut => ('cutter', 1),
      GameEventType.pizzaBoxed => ('box', 1),
      GameEventType.refused => ('error', 1),
      GameEventType.dayFinished => ('star', 2),
    };
    audio.play(sound);
    if (e.type == GameEventType.customerServed) audio.play('coin', volume: .8);
    if (e.type == GameEventType.ovenLoaded) audio.play('sizzle', volume: .7);
    if (!haptics) return;
    switch (buzz) {
      case 1:
        HapticFeedback.lightImpact();
      case 2:
        HapticFeedback.mediumImpact();
      case 3:
        _tick();
    }
  }
}
