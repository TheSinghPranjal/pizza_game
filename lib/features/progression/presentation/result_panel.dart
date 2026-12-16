import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../../restaurant/domain/game_session.dart';
import '../domain/reward_manager.dart';
import 'day_card.dart';

/// End of the day. Always kind: a missed target is "nearly", never "failed".
class ResultPanel extends ConsumerWidget {
  const ResultPanel({super.key, required this.result, required this.session, required this.onLeave});
  final DayResult result;
  final GameSession session;
  final void Function(String) onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = result, starred = r.mode != GameMode.relaxed && r.mode != GameMode.freeCooking, good = r.passed || !starred;
    final catalog = ref.read(catalogProvider), story = r.mode == GameMode.story, hasNext = story && r.passed && r.number < catalog.levels.length;
    final home = story
        ? '/map'
        : r.mode == GameMode.challenge
        ? '/challenges'
        : '/';
    Widget line(String icon, String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          GameIcon(icon, size: 56),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: Type.body(36))),
          Text(value, style: Type.title(44)),
        ],
      ),
    );
    return Scrim(
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: .6, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.elasticOut,
          builder: (_, s, child) => Transform.scale(scale: s, child: child),
          child: SizedBox(
            width: 1440,
            child: SketchPanel(
              padding: const EdgeInsets.fromLTRB(50, 40, 60, 44),
              child: Row(
                children: [
                  Image.asset('assets/images/characters/chef_${good ? 'cheer' : 'wave'}.webp', height: 560, excludeFromSemantics: true),
                  const SizedBox(width: 40),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(good ? (r.stars == 3 ? 'What a day!' : 'Well done, chef!') : 'So close!', style: Type.title(84, color: context.skin.tomato)),
                        if (starred) StarRow(r.stars, size: 110),
                        if (!good) Text('A little more practice and this day is yours.', style: Type.body(34)),
                        const SizedBox(height: 12),
                        line('people', r.lost == 0 ? 'Guests served' : 'Guests served (${r.lost} left early)', '${r.served}'),
                        line('star', 'Perfect pizzas', '${r.perfect}'),
                        line('coin', 'Sales and tips', '${r.coins} + ${r.tips}'),
                        if (session.level.objective != null)
                          line(
                            r.passed && r.objectiveMet ? 'check' : 'trophy',
                            session.level.objective!.text,
                            !r.passed || !r.objectiveMet
                                ? '–'
                                : r.objectiveReward > 0
                                ? '+${r.objectiveReward}'
                                : 'Done',
                          ),
                        line('bag', 'Into the piggy bank', '+${r.payout}'),
                        const SizedBox(height: 26),
                        Row(
                          children: [
                            SketchButton(text: story ? 'Map' : 'Done', icon: 'home', color: 'cream', height: 118, onTap: () => onLeave(home)),
                            const SizedBox(width: 18),
                            SketchButton(
                              text: 'Again',
                              icon: 'undo',
                              color: good ? 'cream' : 'green',
                              height: 118,
                              onTap: () => ref.read(gameProvider.notifier).startLevel(session.level, session.mode, timeLimitMs: session.timeLimitMs),
                            ),
                            const SizedBox(width: 18),
                            if (hasNext)
                              Flexible(
                                child: SketchButton(
                                  text: 'Next day',
                                  icon: 'play',
                                  color: 'green',
                                  height: 118,
                                  onTap: () async {
                                    final level = catalog.day(r.number + 1);
                                    if (await showDayCard(context, level)) ref.read(gameProvider.notifier).startLevel(level, GameMode.story);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
