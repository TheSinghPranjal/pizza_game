import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../../restaurant/domain/game_session.dart';
import 'day_card.dart';

class ChallengesScreen extends ConsumerWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider).data, all = ref.read(catalogProvider).challenges;
    return Scaffold(
      body: Stage(
        background: 'home',
        builder: (context, stage) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                children: [
                  RoundButton(icon: 'back', label: 'Back', size: 116, onTap: () => context.go('/')),
                  const SizedBox(width: 26),
                  Text(
                    'Special Challenges',
                    style: Type.title(82, color: Palette.cream).copyWith(shadows: Type.outline(Palette.ink, 4)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 640,
                    mainAxisExtent: 264,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 18,
                  ),
                  itemCount: all.length,
                  itemBuilder: (context, i) {
                    final l = all[i], open = p.highestDay >= l.unlockDay;
                    return Pressable(
                      label: l.name,
                      onTap: !open
                          ? null
                          : () async {
                              if (!await showDayCard(context, l) || !context.mounted) return;
                              ref.read(gameProvider.notifier).startLevel(l, GameMode.challenge);
                              context.go('/kitchen');
                            },
                      child: SketchPanel(
                        kind: open ? PanelKind.paper : PanelKind.cream,
                        padding: const EdgeInsets.all(30),
                        child: Opacity(
                          opacity: open ? 1 : .6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.name, maxLines: 1, style: Type.title(48, color: context.skin.tomato)),
                              Expanded(child: Text(l.focus, maxLines: 2, style: Type.body(31))),
                              if (open)
                                StarRow(p.challengeStars[l.number] ?? 0, size: 56)
                              else
                                Row(
                                  children: [
                                    const GameIcon('lock', size: 50),
                                    Text('  Reach day ${l.unlockDay}', style: Type.body(31)),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
