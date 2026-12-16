import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../orders/domain/order.dart';
import '../../restaurant/presentation/kitchen_shared.dart';
import '../domain/customer.dart';

/// The queue of guests, with everyone's order always in view.
class CustomerArea extends ConsumerWidget {
  const CustomerArea({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(gameProvider);
    if (view == null) return const SizedBox.shrink();
    final guests = view.game.customers.present.toList(), firstWaiting = guests.where((o) => o.status == OrderStatus.waiting).firstOrNull;
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight / (view.session.level.maxWaiting > 3 ? 4 : 3);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, o) in guests.indexed)
              AnimatedPositioned(
                key: ValueKey(o.id),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                left: 0,
                right: 0,
                top: i * h,
                height: h,
                child: _Guest(order: o, revision: view.revision, isTarget: identical(o, firstWaiting)),
              ),
          ],
        );
      },
    );
  }
}

class _Guest extends ConsumerWidget {
  const _Guest({required this.order, required this.revision, required this.isTarget});
  final CustomerOrder order;
  final int revision;
  final bool isTarget;

  String get _mood {
    if (order.status == OrderStatus.served) return order.satisfaction! >= .65 ? 'eating' : 'neutral';
    if (order.status == OrderStatus.departed) return 'worried';
    return switch (order.patienceState) {
      PatienceState.happy => order.status == OrderStatus.readyToServe ? 'happy' : 'neutral',
      PatienceState.okay => 'neutral',
      PatienceState.low => 'worried',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guest = ref.read(catalogProvider).customer(order.spec.customerId), game = ref.read(gameProvider.notifier);
    final active = ref.read(gameProvider)!.session.activeOrderId == order.id;
    final card = LayoutBuilder(
      builder: (context, box) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -22,
            bottom: 0,
            top: -10,
            width: box.maxWidth * .56,
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: double.infinity,
                child: SizedBox(
                  height: box.maxWidth * .66,
                  child: CustomerFigure(id: guest.id, mood: _mood),
                ),
              ),
            ),
          ),
          Positioned(
            left: box.maxWidth * .46,
            right: 0,
            top: 8,
            bottom: 8,
            child: SketchPanel(
              kind: PanelKind.bubble,
              scale: 2.2,
              padding: const EdgeInsets.fromLTRB(32, 12, 14, 12),
              child: switch (order.status) {
                OrderStatus.waiting => _Hello(guest: guest, pulseKey: isTarget ? ref.read(targetKeysProvider)('guest') : null),
                OrderStatus.served || OrderStatus.departed => _Goodbye(order: order, guest: guest),
                _ => _MiniOrder(order: order, active: active),
              },
            ),
          ),
        ],
      ),
    );
    return DragTarget<BoxDrag>(
      onWillAcceptWithDetails: (_) => order.isOpen,
      onAcceptWithDetails: (d) => game.act((g) => g.servePizza(d.data.pizzaId, order.id)),
      builder: (context, over, _) => Pressable(
        quiet: true,
        label: '${guest.name}, order ${order.orderNumber}',
        onTap: !order.isOpen ? null : () => game.act((g) => order.status == OrderStatus.waiting ? g.acceptOrder(order.id) : g.selectOrder(order.id)),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: -1, end: order.status == OrderStatus.departed ? -1.2 : 0),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutBack,
          builder: (_, t, child) => FractionalTranslation(translation: Offset(t, 0), child: child),
          child: AnimatedScale(scale: over.isNotEmpty ? 1.06 : 1, duration: const Duration(milliseconds: 120), child: card),
        ),
      ),
    );
  }
}

class _Hello extends StatelessWidget {
  const _Hello({required this.guest, this.pulseKey});
  final CustomerProfile guest;
  final Key? pulseKey;

  @override
  Widget build(BuildContext context) => Pulse(
    key: pulseKey,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Flexible(child: GameIcon('bell', size: 72)),
        Text('Order!', style: Type.title(36, color: context.skin.tomato)),
        if (guest.personality.type == PersonalityType.vip) Text('VIP', style: Type.title(28, color: context.skin.basil)),
      ],
    ),
  );
}

class _Goodbye extends StatelessWidget {
  const _Goodbye({required this.order, required this.guest});
  final CustomerOrder order;
  final CustomerProfile guest;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(
      width: 190,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            order.status == OrderStatus.departed
                ? 'Maybe another day…'
                : order.satisfaction! >= .65
                ? guest.thanks
                : guest.notQuite,
            textAlign: TextAlign.center,
            style: Type.body(27),
          ),
          if (order.earned > 0)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GameIcon('coin', size: 44),
                Text(' +${order.earned}', style: Type.title(38, color: context.skin.basil)),
              ],
            ),
        ],
      ),
    ),
  );
}

class _MiniOrder extends ConsumerWidget {
  const _MiniOrder({required this.order, required this.active});
  final CustomerOrder order;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(catalogProvider), s = order.spec, foods = {s.sauceId, s.cheeseId, ...s.toppings.map((t) => t.id)};
    final (icon, word) = switch (order.status) {
      OrderStatus.baking => ('flame', 'Baking'),
      OrderStatus.finishing => ('check', 'Cut it'),
      OrderStatus.readyToServe => ('bag', 'Serve!'),
      OrderStatus.preparing => ('hand', 'Making'),
      _ => ('clock', 'To do'),
    };
    return Column(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: active ? Palette.cheese : Palette.paper,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Palette.ink, width: 3),
              ),
              child: Text('#${order.orderNumber}', style: Type.title(30, color: Palette.ink)),
            ),
            const Spacer(),
            Text(s.isFree ? '' : s.size.name[0].toUpperCase(), style: Type.title(34, color: context.skin.tomato)),
          ],
        ),
        Expanded(
          child: Center(
            child: s.isFree
                ? const GameIcon('wand', size: 64)
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      // One row while it stays readable, then two.
                      width: 48.0 * (foods.length <= 5 ? foods.length : (foods.length / 2).ceil()),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 2,
                        children: [
                          for (final id in foods)
                            c.ingredient(id).preparedAsset == null ? RawIcon(id, size: 46) : PieceIcon(c.ingredient(id).preparedAsset!, size: 46),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
        Row(
          children: [
            GameIcon(icon, size: 32),
            Expanded(child: FitText(' $word', style: Type.body(25))),
            if (order.patienceMs > 0) _Patience(order: order),
          ],
        ),
      ],
    );
  }
}

class _Patience extends ConsumerWidget {
  const _Patience({required this.order});
  final CustomerOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListenableBuilder(
    listenable: ref.read(gameProvider.notifier).clock,
    builder: (_, _) {
      final (face, color) = switch (order.patienceState) {
        PatienceState.happy => ('mood_happy', Palette.basil),
        PatienceState.okay => ('mood_ok', Palette.cheese),
        PatienceState.low => ('mood_low', Palette.tomato),
      };
      return SizedBox(
        width: 62,
        height: 50,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            GameIcon(face, size: 38),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SketchBar(value: order.patience, color: color, height: 14),
            ),
          ],
        ),
      );
    },
  );
}

/// A guest who breathes, hops when happy, and changes expression.
class CustomerFigure extends StatefulWidget {
  const CustomerFigure({super.key, required this.id, required this.mood});
  final String id;
  final String mood;

  @override
  State<CustomerFigure> createState() => _CustomerFigureState();
}

class _CustomerFigureState extends State<CustomerFigure> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lively = widget.mood == 'happy' || widget.mood == 'eating';
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform(alignment: Alignment.bottomCenter, transform: Matrix4.diagonal3Values(1 - t * .008, 1 + t * (lively ? .035 : .016), 1), child: child);
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Image.asset(
          'assets/images/characters/${widget.id}_${widget.mood}.webp',
          key: ValueKey(widget.mood),
          fit: BoxFit.contain,
          alignment: Alignment.bottomCenter,
          excludeFromSemantics: true,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}
