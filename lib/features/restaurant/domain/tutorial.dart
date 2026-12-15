import '../../ingredients/domain/ingredient.dart';
import '../../kitchen/domain/kitchen_task.dart';
import '../../orders/domain/order.dart';
import '../../pizza_builder/domain/pizza.dart';
import 'restaurant_game_controller.dart';

/// One guided step. [target] names the part of the kitchen to point at.
class TutorialStep {
  const TutorialStep(this.id, this.target, this.text, this.isDone);
  final String id;
  final String target;
  final String text;

  /// Read from game state, so a restored day resumes at the right step.
  final bool Function(RestaurantGameController g) isDone;
}

abstract final class Tutorial {
  static const lastDay = 5;

  static bool _served(RestaurantGameController g) => g.session.served > 0;
  static Pizza? _first(RestaurantGameController g) => g.session.pizzas.firstOrNull;
  static bool _past(RestaurantGameController g, bool Function(Pizza p) f) => _served(g) || (_first(g) != null && f(_first(g)!));
  static bool _cooked(Pizza p) => p.stage != PizzaStage.assembling;

  static final _accept = TutorialStep(
    'accept',
    'guest',
    'A hungry guest! Tap to take the order.',
    (g) => _served(g) || g.session.orders.any((o) => o.status != OrderStatus.waiting),
  );

  static final _dough = [
    TutorialStep('take', 'dough_take', 'Take a ball of dough.', (g) => g.session.dough != null || g.session.doughRack.isNotEmpty || _past(g, (_) => true)),
    TutorialStep(
      'roll',
      'bench',
      'Roll back and forth until it fills the M ring.',
      (g) => (g.session.dough?.size?.index ?? 0) >= 1 || g.session.doughRack.isNotEmpty || _past(g, (_) => true),
    ),
    TutorialStep('ready', 'dough_ready', 'Lovely! Tap Ready.', (g) => g.session.doughRack.isNotEmpty || _past(g, (_) => true)),
    TutorialStep('base', 'board', 'Tap the base to put it on the board.', (g) => _past(g, (_) => true)),
  ];

  static final _build = [
    TutorialStep('sauce', 'bowl:tomato_sauce', 'Pick the sauce, then swipe it all over the pizza.', (g) => _past(g, (p) => p.sauceCoverage > .8 || _cooked(p))),
    TutorialStep(
      'cheese',
      'bowl:mozzarella',
      'Pick the cheese and sprinkle it on. The ticket shows how much.',
      (g) => _past(g, (p) => p.countOf('mozzarella') >= 4 || _cooked(p)),
    ),
  ];

  static final _finish = [
    TutorialStep('oven', 'to_oven', 'Into the oven!', (g) => _past(g, _cooked)),
    TutorialStep(
      'remove',
      'oven',
      'Wait for the green zone and the bell, then tap the pizza.',
      (g) => _past(g, (p) => p.stage.index >= PizzaStage.cutting.index),
    ),
    TutorialStep('slices', 'slices', 'How many slices? Check the ticket.', (g) => _past(g, (p) => p.plannedSlices > 0)),
    TutorialStep('cut', 'board', 'Swipe across the pizza to cut it.', (g) => _past(g, (p) => p.isFullyCut)),
    TutorialStep('box', 'box', 'Pop it in a box.', (g) => _past(g, (p) => p.stage.index >= PizzaStage.boxed.index)),
    TutorialStep('serve', 'serve', 'Serve it, or drag the box to your guest!', _served),
  ];

  static bool _hasUsed(RestaurantGameController g, String id) => g.inventory.prepared(id) > 0 || _past(g, (p) => p.sauceId == id || p.countOf(id) > 0);
  static KitchenTask? _task(RestaurantGameController g, StationId s) => g.preparation.current(s);

  static TutorialStep _pick(String id, StationId s, String text) =>
      TutorialStep('pick_$id', 'raw:$id', text, (g) => _hasUsed(g, id) || _task(g, s)?.ingredientId == id);

  static final Map<int, List<TutorialStep>> days = {
    1: [_accept, ..._dough, ..._build, ..._finish],
    2: [
      _accept,
      _pick('tomato_sauce', StationId.sauce, 'The sauce bowl is empty. Open the pot and choose Tomato Sauce.'),
      TutorialStep(
        'add',
        'bench',
        'Drop every ingredient into the pot.',
        (g) => _hasUsed(g, 'tomato_sauce') || (_task(g, StationId.sauce)?.stepIndex ?? 0) >= 1,
      ),
      TutorialStep('stir', 'bench', 'Stir round and round.', (g) => _hasUsed(g, 'tomato_sauce') || (_task(g, StationId.sauce)?.stepIndex ?? 0) >= 2),
      TutorialStep(
        'meanwhile',
        'station:dough',
        'It can simmer alone. Roll some dough while you wait!',
        (g) => g.session.dough != null || g.session.doughRack.isNotEmpty || _past(g, (_) => true),
      ),
      TutorialStep('collect', 'station:sauce', 'When the sauce is ready, go back and collect it.', (g) => _hasUsed(g, 'tomato_sauce')),
      TutorialStep('spread', 'bowl:tomato_sauce', 'Place your base, then spread the fresh sauce.', (g) => _past(g, (p) => p.sauceCoverage > .6)),
    ],
    3: [
      _accept,
      _pick('mozzarella', StationId.cheese, 'We need cheese. Open the grater and take a block.'),
      TutorialStep(
        'grate',
        'bench',
        'Rub the cheese up and down on the grater.',
        (g) => g.inventory.prepared('mozzarella') > 5 || _past(g, (p) => p.countOf('mozzarella') > 0),
      ),
      TutorialStep('sprinkle', 'bowl:mozzarella', 'Make the pizza and sprinkle your own cheese.', (g) => _past(g, (p) => p.countOf('mozzarella') >= 4)),
    ],
    4: [
      _accept,
      _pick('tomato', StationId.vegetable, 'This guest wants tomato and basil. Open the chopping board and pick a tomato.'),
      TutorialStep('chop', 'bench', 'Swipe or tap to chop.', (g) => _hasUsed(g, 'tomato')),
      _pick('basil', StationId.vegetable, 'Now the basil.'),
      TutorialStep('chop2', 'bench', 'Pluck the leaves with a few swipes.', (g) => _hasUsed(g, 'basil')),
      TutorialStep(
        'helper',
        'wand',
        'Pick a topping, then tap the wand and it finds a good spot.',
        (g) => _past(g, (p) => p.countOf('tomato') + p.countOf('basil') >= 5),
      ),
    ],
    5: [
      _accept,
      TutorialStep('bake_first', 'board', 'Make the first pizza and send it to the oven.', (g) => _past(g, _cooked)),
      TutorialStep(
        'second',
        'station:dough',
        'Do not wait! Start the next order while this one bakes.',
        (g) =>
            g.session.served > 0 ||
            g.session.maxParallel >= 2 &&
                g.session.pizzas.any(_cooked) &&
                (g.session.dough != null || g.session.doughRack.isNotEmpty || g.session.pizzas.length > 1),
      ),
      TutorialStep('serve_both', 'serve', 'Slice, box and serve. You are a real chef now!', (g) => g.session.served >= 1),
    ],
  };

  /// The step to show now, or null.
  static TutorialStep? current(RestaurantGameController g, Set<String> finished) {
    for (final s in days[g.session.level.number] ?? const <TutorialStep>[]) {
      if (!finished.contains(key(g.session.level.number, s)) && !s.isDone(g)) return s;
    }
    return null;
  }

  static String key(int day, TutorialStep s) => 'day$day.${s.id}';
}
