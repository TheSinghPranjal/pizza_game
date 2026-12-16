import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../domain/upgrade.dart';

class UpgradesScreen extends ConsumerWidget {
  const UpgradesScreen({super.key});

  static const _art = {
    'oven_speed': 'icons/flame',
    'oven_slots': 'equipment/oven',
    'oven_count': 'equipment/oven',
    'dough': 'equipment/rolling_pin',
    'grater': 'equipment/grater',
    'knife': 'equipment/knife',
    'sauce': 'equipment/spoon',
    'storage': 'ingredients/bowls/empty',
    'assembly': 'icons/wand',
    'decor': 'icons/bell',
    'kitchen': 'equipment/pan',
  };

  /// The gain in plain numbers.
  static String describe(Upgrade u, int level) {
    final v = u.effects[level];
    return switch (u.id) {
      'oven_speed' || 'dough' => '${(v * 100).round()}% speed',
      'grater' => '${(10 * v).round()} portions per block',
      'knife' => '${(100 / v).round()}% of the chops',
      'sauce' => '${4 + v.round()} servings per pot',
      'storage' => '${24 + v.round()} pieces per bowl',
      'assembly' => '${v.round()} piece${v == 1 ? '' : 's'} per tap',
      'decor' => '+${((v - 1) * 100).round()}% patience and tips',
      'oven_slots' => '${v.round()} pizza${v == 1 ? '' : 's'} per oven',
      'oven_count' => '${v.round()} oven${v == 1 ? '' : 's'}',
      _ => '${v.round()} signature recipe${v == 1 ? '' : 's'}',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider).data, all = ref.read(catalogProvider).upgrades;
    return Scaffold(
      body: Stage(
        background: 'kitchen',
        builder: (context, stage) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                children: [
                  RoundButton(icon: 'back', label: 'Back', size: 116, onTap: () => context.go('/map')),
                  const SizedBox(width: 26),
                  Text(
                    'Restaurant Upgrades',
                    style: Type.title(82, color: Palette.cream).copyWith(shadows: Type.outline(Palette.ink, 4)),
                  ),
                  const Spacer(),
                  IconTag(icon: 'coin', text: '${p.coins}', height: 100),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 780,
                    mainAxisExtent: 270,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                  ),
                  itemCount: all.length,
                  itemBuilder: (context, i) {
                    final u = all[i], level = p.upgrades[u.id] ?? 0, maxed = level >= u.maxLevel, open = p.highestDay >= u.unlockDay;
                    final afford = !maxed && open && p.coins >= u.costs[level];
                    return SketchPanel(
                      kind: open ? PanelKind.paper : PanelKind.cream,
                      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
                      child: Row(
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              open
                                  ? Image.asset('assets/images/${_art[u.id]}.webp', width: 124, height: 124, excludeFromSemantics: true)
                                  : const GameIcon('lock', size: 116),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  for (var k = 0; k < u.maxLevel; k++)
                                    Container(
                                      width: 24,
                                      height: 24,
                                      margin: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: k < level ? Palette.basil : Palette.paper,
                                        border: Border.all(color: Palette.ink, width: 3),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(width: 22),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FitText(u.name, style: Type.title(46, color: context.skin.tomato)),
                                FitText(u.text, style: Type.body(28, color: context.skin.inkSoft)),
                                const Spacer(),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        maxed ? describe(u, level) : 'Now: ${describe(u, level)}\nNext: ${describe(u, level + 1)}',
                                        maxLines: 4,
                                        style: Type.body(26, bold: true),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (maxed)
                                      const GameIcon('trophy', size: 80)
                                    else if (!open)
                                      Text('Day ${u.unlockDay}', style: Type.title(38))
                                    else
                                      SketchButton(
                                        text: '${u.costs[level]}',
                                        icon: 'coin',
                                        color: 'green',
                                        height: 98,
                                        onTap: afford
                                            ? () {
                                                ref.read(progressProvider.notifier).buy(u);
                                                ref.read(feedbackProvider).reward();
                                              }
                                            : null,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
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
