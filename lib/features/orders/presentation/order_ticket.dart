import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../pizza_builder/domain/pizza.dart';
import '../../pizza_builder/domain/pizza_builder_service.dart';
import '../domain/order.dart';

/// The active order in full, ticked off as the pizza comes together.
class OrderTicket extends ConsumerWidget {
  const OrderTicket({super.key});

  static const bakeWords = {BakePreference.light: 'Light', BakePreference.perfect: 'Golden', BakePreference.wellDone: 'Well done'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(gameProvider), o = view?.session.activeOrder;
    if (o == null) {
      return SketchPanel(
        kind: PanelKind.ticket,
        padding: const EdgeInsets.all(26),
        child: Center(
          child: Text(
            view?.session.openOrders.isEmpty ?? true ? 'Guests are on their way…' : 'Tap a guest to take the order',
            textAlign: TextAlign.center,
            style: Type.body(32, color: context.skin.inkSoft),
          ),
        ),
      );
    }
    final c = ref.read(catalogProvider), s = o.spec, p = view!.session.pizzaFor(o.id), recipe = c.recipe(s.recipeId);
    int have(ToppingRequirement t) => p?.placements.where((q) => q.ingredientId == t.id && PizzaBuilderService.inHalf(q, t.half)).length ?? 0;
    Widget picture(String id) => c.ingredient(id).preparedAsset == null ? RawIcon(id, size: 50) : PieceIcon(c.ingredient(id).preparedAsset!, size: 50);

    return SketchPanel(
      kind: PanelKind.ticket,
      padding: const EdgeInsets.fromLTRB(30, 22, 30, 40),
      child: LayoutBuilder(
        builder: (context, box) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: math.max(box.maxWidth, 262),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('#${o.orderNumber} ${c.customer(s.customerId).name}', maxLines: 1, style: Type.body(27, color: context.skin.inkSoft)),
                Text(
                  s.isFree
                      ? 'Surprise me!'
                      : s.isHalfAndHalf
                      ? 'Half & Half'
                      : recipe.name,
                  maxLines: 2,
                  style: Type.title(38, color: context.skin.tomato),
                ),
                if (s.isFree)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text('Any size, any sauce, any toppings. Have fun!', style: Type.body(30)),
                  )
                else ...[
                  _Fact(
                    label: s.size.name,
                    trailing: s.crust == CrustType.regular ? '' : '${s.crust.name} crust',
                    done: p == null ? null : p.size == s.size && p.crust == s.crust,
                  ),
                  const _Rule(),
                  _Line(
                    picture: picture(s.sauceId),
                    text: c.ingredient(s.sauceId).name.replaceAll(' Sauce', ''),
                    done: p?.sauceId == s.sauceId && p!.sauceCoverage > .8,
                    wrong: p?.sauceId != null && p!.sauceId != s.sauceId,
                  ),
                  _Line(picture: picture(s.cheeseId), text: c.ingredient(s.cheeseId).name, have: p?.countOf(s.cheeseId) ?? 0, want: s.cheeseCount),
                  for (final t in s.toppings) _Line(picture: picture(t.id), text: c.ingredient(t.id).name, have: have(t), want: t.count, half: t.half),
                  const _Rule(),
                  Row(
                    children: [
                      const GameIcon('flame', size: 38),
                      Expanded(child: FitText(bakeWords[s.bake]!, style: Type.body(26))),
                      Text(' ${s.sliceCount} slices', style: Type.body(26)),
                    ],
                  ),
                  if (s.note.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Color.lerp(Palette.cream, Palette.cheese, .45), borderRadius: BorderRadius.circular(14)),
                      child: Text(s.note, style: Type.body(25, bold: true, color: Palette.ink)),
                    ),
                ],
                if (p != null && p.stage == PizzaStage.baking)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('In the oven now', style: Type.body(26, color: context.skin.basil)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 7),
    height: 3,
    decoration: BoxDecoration(color: context.skin.text.withValues(alpha: .25), borderRadius: BorderRadius.circular(2)),
  );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.trailing, this.done});
  final String label;
  final String trailing;
  final bool? done;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFF1CF92),
          border: Border.all(color: Palette.ink, width: 3),
        ),
        child: Text(label[0].toUpperCase(), style: Type.title(28, color: Palette.ink)),
      ),
      const SizedBox(width: 8),
      Expanded(child: FitText(trailing.isEmpty ? '${label[0].toUpperCase()}${label.substring(1)}' : trailing, style: Type.body(27))),
      if (done != null) GameIcon(done! ? 'check' : 'close', size: 34),
    ],
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.picture, required this.text, this.done, this.wrong = false, this.have, this.want, this.half = PizzaHalf.whole});
  final Widget picture;
  final String text;
  final bool? done;
  final bool wrong;
  final int? have;
  final int? want;
  final PizzaHalf half;

  @override
  Widget build(BuildContext context) {
    final ok = done ?? have! >= want!, over = want != null && have! > want! + 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          picture,
          const SizedBox(width: 6),
          Expanded(
            child: FitText(text, style: Type.body(25, color: ok ? context.skin.inkSoft : null)),
          ),
          if (half != PizzaHalf.whole)
            Padding(
              padding: const EdgeInsets.only(right: 5),
              child: CustomPaint(size: const Size.square(30), painter: _HalfPainter(half == PizzaHalf.left)),
            ),
          if (wrong)
            const GameIcon('close', size: 34)
          else if (ok && !over)
            const GameIcon('check', size: 34)
          else if (want != null)
            Text(have == 0 ? '×$want' : '$have/$want', style: Type.title(29, color: over ? context.skin.tomato : null))
          else
            const SizedBox(width: 34),
        ],
      ),
    );
  }
}

class _HalfPainter extends CustomPainter {
  const _HalfPainter(this.left);
  final bool left;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(2);
    canvas
      ..drawArc(box, left ? 1.5708 : -1.5708, 3.1416, true, Paint()..color = Palette.coral)
      ..drawOval(
        box,
        Paint()
          ..color = Palette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      )
      ..drawLine(
        box.topCenter,
        box.bottomCenter,
        Paint()
          ..color = Palette.ink
          ..strokeWidth = 3,
      );
  }

  @override
  bool shouldRepaint(_HalfPainter old) => old.left != left;
}
