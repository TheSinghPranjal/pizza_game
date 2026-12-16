import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../domain/level_config.dart';

/// Shows what a day holds. Resolves to true when the player wants to start.
Future<bool> showDayCard(BuildContext context, LevelConfig level) async => await showStageDialog<bool>(context, builder: (_) => DayCard(level: level)) ?? false;

class DayCard extends ConsumerWidget {
  const DayCard({super.key, required this.level});
  final LevelConfig level;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = level, c = ref.read(catalogProvider), p = ref.read(progressProvider).data, challenge = l.id.startsWith('challenge');
    final stars = (challenge ? p.challengeStars : p.stars)[l.number] ?? 0, shown = l.ingredients.where((i) => i != 'dough').toList();
    Widget fact(String icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          GameIcon(icon, size: 56),
          const SizedBox(width: 16),
          Expanded(child: Text(text, style: Type.body(35))),
        ],
      ),
    );
    return SizedBox(
      width: 1280,
      child: SketchPanel(
        padding: const EdgeInsets.fromLTRB(60, 44, 60, 44),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(challenge ? 'Special challenge' : 'Day ${l.number}', style: Type.title(46, color: context.skin.basil)),
                      Text(l.name, maxLines: 1, style: Type.title(78, color: context.skin.tomato)),
                    ],
                  ),
                ),
                StarRow(stars, size: 84),
              ],
            ),
            Text(l.focus, style: Type.body(36, color: context.skin.inkSoft)),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      fact('people', '${l.customerCount} guest${l.customerCount == 1 ? '' : 's'}'),
                      fact('coin', 'Earn ${l.targetCoins} coins'),
                      if (l.objective != null) fact('trophy', '${l.objective!.text} (+${l.objective!.reward})'),
                      if (l.limitedStock) fact('bag', 'Tight stock. Extra food costs coins'),
                      if (l.ovens > 1) fact('flame', '${l.ovens} ovens'),
                    ],
                  ),
                ),
                const SizedBox(width: 30),
                SizedBox(
                  width: 430,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final i in shown.take(18)) Semantics(label: c.ingredient(i).name, child: RawIcon(i, size: 64))],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SketchButton(text: 'Not yet', color: 'cream', height: 120, onTap: () => Navigator.pop(context, false)),
                const SizedBox(width: 24),
                SketchButton(text: 'Open shop', icon: 'bell', color: 'green', height: 120, fontSize: 50, onTap: () => Navigator.pop(context, true)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
