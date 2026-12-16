import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../kitchen/domain/kitchen_task.dart';
import '../../progression/domain/level_config.dart';
import '../../progression/domain/reward_manager.dart';
import '../domain/game_session.dart';
import 'kitchen_shared.dart';

class StatusBar extends ConsumerWidget {
  const StatusBar({super.key, required this.onPause});
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(gameProvider);
    if (view == null) return const SizedBox.shrink();
    final s = view.session, l = s.level, earned = s.coins + s.tips, story = s.mode == GameMode.story || s.mode == GameMode.challenge;
    final running = view.game.tasks.open.where((t) => t.taskType != TaskType.dough).toList(), obj = l.objective;
    return Row(
      children: [
        RoundButton(icon: 'pause', label: 'Pause', onTap: onPause, size: 100),
        const SizedBox(width: 14),
        SketchPanel(
          scale: 2.6,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.mode == GameMode.story ? 'Day ${l.number}' : l.name, style: Type.title(38, color: context.skin.tomato)),
              if (s.mode == GameMode.story) Text(l.name, style: Type.body(23)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SketchPanel(
          scale: 2.6,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GameIcon('coin', size: 58),
              const SizedBox(width: 8),
              if (story)
                SizedBox(
                  width: 190,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('$earned', style: Type.title(34)),
                          StarRow(
                            earned >= l.threeStarCoins
                                ? 3
                                : earned >= l.twoStarCoins
                                ? 2
                                : earned >= l.targetCoins
                                ? 1
                                : 0,
                            size: 32,
                          ),
                        ],
                      ),
                      SketchBar(value: earned / l.threeStarCoins, color: Palette.cheese, height: 20),
                    ],
                  ),
                )
              else
                Text('$earned', style: Type.title(44)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (!s.rules.endless)
          IconTag(icon: 'people', text: s.mode == GameMode.timeChallenge ? '${s.served}/${l.targetCoins}' : '${s.customersLeft}', height: 88)
        else
          IconTag(icon: 'check', text: '${s.served}', height: 88),
        if (s.timeLimitMs != null || obj?.type == ObjectiveType.fast) ...[const SizedBox(width: 12), _Countdown(endMs: s.timeLimitMs ?? obj!.value * 1000)],
        if (obj != null && obj.type != ObjectiveType.fast) ...[
          const SizedBox(width: 12),
          Flexible(
            flex: 3,
            child: _Objective(session: s, objective: obj),
          ),
        ],
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 88,
            child: ListView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              children: [
                for (final t in running.reversed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: TaskRing(
                      task: t,
                      size: 84,
                      child: t.taskType == TaskType.bake
                          ? const GameIcon('flame', size: 48)
                          : t.taskType == TaskType.delivery
                          ? const GameIcon('cart', size: 46)
                          : RawIcon(t.ingredientId!, size: 50),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Countdown extends ConsumerWidget {
  const _Countdown({required this.endMs});
  final int endMs;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListenableBuilder(
    listenable: ref.read(gameProvider.notifier).clock,
    builder: (_, _) {
      final left = ((endMs - ref.read(gameProvider.notifier).clock.value) / 1000).ceil().clamp(0, 5999);
      return IconTag(icon: 'clock', text: '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}', height: 88);
    },
  );
}

class _Objective extends StatelessWidget {
  const _Objective({required this.session, required this.objective});
  final GameSession session;
  final LevelObjective objective;

  @override
  Widget build(BuildContext context) {
    final broken = switch (objective.type) {
      ObjectiveType.happyAll => session.lost > 0,
      ObjectiveType.noBurn => session.burnt > 0,
      ObjectiveType.noWaste => session.discarded > 0,
      _ => false,
    };
    final counting = switch (objective.type) {
      ObjectiveType.perfect => ' ${session.perfect}/${objective.value}',
      ObjectiveType.parallel => ' ${session.maxParallel}/${objective.value}',
      _ => '',
    };
    final won = counting.isNotEmpty && const RewardManager().objectiveMet(session);
    return SketchPanel(
      scale: 2.6,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameIcon(
            broken
                ? 'close'
                : won
                ? 'check'
                : 'trophy',
            size: 46,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text('${objective.text}$counting', maxLines: 2, overflow: TextOverflow.ellipsis, style: Type.body(25)),
          ),
        ],
      ),
    );
  }
}
