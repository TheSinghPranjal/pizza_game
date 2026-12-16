import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../../restaurant/domain/restaurant_game_controller.dart';
import '../../restaurant/presentation/kitchen_shared.dart';
import '../domain/ingredient.dart';

/// Prepared food in bowls. Bowls the active order needs come first.
class IngredientShelf extends ConsumerWidget {
  const IngredientShelf({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(gameProvider);
    if (view == null) return const SizedBox.shrink();
    final c = ref.read(catalogProvider), spec = view.session.activeOrder?.spec, need = {...?spec?.ingredientIds};
    final ids = view.session.level.ingredients.where((i) => i != 'dough').toList();
    int rank(String id) =>
        (need.contains(id) ? 0 : 10) +
        switch (c.ingredient(id).category) {
          IngredientCategory.sauce => 0,
          IngredientCategory.cheese => 1,
          _ => 2,
        };
    final order = {for (final (i, id) in ids.indexed) id: i};
    ids.sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : order[a]! - order[b]!);
    return SketchPanel(
      kind: PanelKind.wood,
      scale: 2,
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: ids.length,
        itemBuilder: (_, i) => _Bowl(
          key: ref.read(targetKeysProvider)('bowl:${ids[i]}'),
          item: c.ingredient(ids[i]),
          game: view.game,
          needed: need.contains(ids[i]) && !spec!.isFree,
        ),
      ),
    );
  }
}

class _Bowl extends ConsumerWidget {
  const _Bowl({super.key, required this.item, required this.game, required this.needed});
  final Ingredient item;
  final RestaurantGameController game;
  final bool needed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = game.inventory.prepared(item.id),
        empty = n == 0,
        low = game.inventory.isLow(item.id),
        selected = ref.watch(selectedIngredientProvider) == item.id;
    void tap() {
      if (empty) {
        ref.read(stationProvider.notifier).state = item.prep.station;
        ref.read(gameProvider.notifier).act((g) => g.preparation.current(item.prep.station) == null ? g.startPreparation(item.id) : null);
      } else {
        ref.read(selectedIngredientProvider.notifier).state = item.id;
      }
    }

    final bowl = TweenAnimationBuilder<double>(
      key: ValueKey('${item.id}$empty'),
      tween: Tween(begin: .8, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.elasticOut,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(empty ? 'assets/images/ingredients/bowls/empty.webp' : item.bowlAsset, width: 136, excludeFromSemantics: true),
          if (empty)
            Opacity(
              opacity: .45,
              child: Padding(padding: const EdgeInsets.only(bottom: 20), child: RawIcon(item.id, size: 66)),
            ),
        ],
      ),
    );
    final tile = Pressable(
      onTap: tap,
      label: '${item.name}, $n ready',
      child: SizedBox(
        width: 152,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            if (selected || needed)
              Positioned(
                top: 8,
                bottom: 2,
                left: 4,
                right: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected ? Palette.cheese.withValues(alpha: .85) : Palette.cream.withValues(alpha: context.skin.neededBowl),
                    borderRadius: BorderRadius.circular(26),
                    border: selected ? Border.all(color: Palette.ink, width: 4) : null,
                  ),
                ),
              ),
            Positioned(
              top: 12,
              child: AnimatedSlide(offset: Offset(0, selected ? -.05 : 0), duration: const Duration(milliseconds: 120), child: bowl),
            ),
            Positioned(
              bottom: 8,
              left: 6,
              right: 6,
              child: FitText(item.name, alignment: Alignment.center, style: Type.body(24, color: selected || needed ? Palette.ink : null)),
            ),
            Positioned(
              right: 4,
              top: 2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 48),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: empty
                      ? Palette.tomato
                      : low
                      ? Palette.coral
                      : Palette.cream,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Palette.ink, width: 3),
                ),
                child: Text(
                  '$n',
                  textAlign: TextAlign.center,
                  style: Type.title(28, color: empty ? Palette.cream : Palette.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (empty) return tile;
    final u = StageScale.of(context), picture = item.preparedAsset == null ? RawIcon(item.id, size: 120 * u) : PieceIcon(item.preparedAsset!, size: 120 * u);
    return Draggable<IngredientDrag>(
      data: IngredientDrag(item.id),
      affinity: Axis.vertical,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () => ref.read(selectedIngredientProvider.notifier).state = item.id,
      feedback: Transform.translate(
        offset: Offset(-60 * u, -60 * u),
        child: IgnorePointer(child: picture),
      ),
      child: tile,
    );
  }
}
