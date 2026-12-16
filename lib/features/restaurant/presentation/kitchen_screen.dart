import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/animations/fx_layer.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../../customers/presentation/customer_area.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../ingredients/presentation/ingredient_shelf.dart';
import '../../kitchen/presentation/workbench.dart';
import '../../orders/presentation/order_ticket.dart';
import '../../oven/presentation/oven_panel.dart';
import '../../pizza_builder/presentation/pizza_board.dart';
import '../../pizza_builder/presentation/sprites.dart';
import '../../progression/presentation/result_panel.dart';
import '../domain/game_event.dart';
import '../domain/game_session.dart';
import 'kitchen_shared.dart';
import 'status_bar.dart';
import 'tutorial_overlay.dart';

class KitchenScreen extends ConsumerStatefulWidget {
  const KitchenScreen({super.key});
  @override
  ConsumerState<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends ConsumerState<KitchenScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_frame);
  late final GameNotifier _game = ref.read(gameProvider.notifier);
  final _fx = FxController();
  Duration _last = Duration.zero;
  String? _note;
  Timer? _noteTimer;
  String? _run;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _game.addEventListener(_onEvent);
    _ticker.start();
    // Keeps the day's decoded pictures alive until the kitchen closes.
    ref.listenManual(spritesProvider, (_, _) {});
    ref.read(audioProvider).music('kitchen');
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareRun());
  }

  /// Loads this day's pictures and resets the workbench.
  void _prepareRun() {
    final v = ref.read(gameProvider);
    if (!mounted || v == null || v.session.runId == _run) return;
    _run = v.session.runId;
    final c = ref.read(catalogProvider);
    unawaited(ref.read(spritesProvider).load([for (final i in v.session.level.ingredients) c.ingredient(i)]));
    ref.read(stationProvider.notifier).state = StationId.dough;
    ref.read(selectedIngredientProvider.notifier).state = null;
  }

  void _frame(Duration now) {
    final dt = (now - _last).inMilliseconds;
    if (dt <= 0) return;
    _last = now;
    // A long gap means the app stalled or slept; LifecycleGate handles real absences.
    _game.tick(dt > 250 ? 250 : dt);
  }

  void _onEvent(GameEvent e) {
    if (!mounted) return;
    switch (e.type) {
      case GameEventType.refused when e.message != null:
        _say(e.message!);
      case GameEventType.customerServed:
        final box = _fx.layerKey.currentContext?.findRenderObject();
        if (box is RenderBox) {
          _fx.emit(Offset(box.size.width * .14, _guestY(e.id!)), e.value >= .85 ? FxKind.sparkle : FxKind.coin, count: 16, color: Palette.cheese);
        }
      case GameEventType.customerLeft:
        _say('A guest had to go. The next one is yours!');
      case GameEventType.delivered:
        _say('Delivery! +${e.value.toInt()} ${ref.read(catalogProvider).ingredient(e.id!).name.toLowerCase()}');
      default:
    }
  }

  /// Height of a guest's place in the queue, in stage pixels.
  double _guestY(String orderId) {
    final v = ref.read(gameProvider)!, i = v.game.customers.present.toList().indexWhere((o) => o.id == orderId);
    final slots = v.session.level.maxWaiting > 3 ? 4 : 3, box = _fx.layerKey.currentContext!.findRenderObject()! as RenderBox;
    return 124 + (box.size.height - 374) / slots * (i.clamp(0, slots - 1) + .5);
  }

  void _say(String text) {
    _noteTimer?.cancel();
    _noteTimer = Timer(const Duration(milliseconds: 2100), () => mounted ? setState(() => _note = null) : null);
    setState(() => _note = text);
  }

  @override
  void dispose() {
    _game.removeEventListener(_onEvent);
    _ticker.dispose();
    _noteTimer?.cancel();
    _fx.dispose();
    super.dispose();
  }

  /// Empties this screen first: it fades out while another kitchen may already be opening.
  void _leave(String to) {
    setState(() => _leaving = true);
    _game.leave();
    context.go(to);
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(gameProvider);
    ref.listen(gameProvider.select((v) => v?.session.runId), (_, _) => WidgetsBinding.instance.addPostFrameCallback((_) => _prepareRun()));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => _game.act((g) => g.setPaused(true)),
      child: Scaffold(
        body: FxScope(
          fx: _fx,
          child: Stage(
            background: 'kitchen',
            builder: (context, stage) {
              if (view == null || _leaving) return const SizedBox.shrink();
              const pad = 18.0, top = 124.0, shelf = 214.0;
              final w = stage.width - pad * 2, left = w * .205, right = w * .35, mid = w - left - right - pad * 2, bottom = stage.height - pad;
              // Square screens have height to spare: give it to the ovens and the bench.
              final ovenH = (stage.height * .26).clamp(270.0, 400.0);
              Widget at(double x, double y, double width, double height, Widget child) =>
                  Positioned(left: x, top: y, width: width, height: height, child: child);
              final midH = bottom - top - shelf - pad;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  at(pad, 14, w, 102, StatusBar(onPause: () => _game.act((g) => g.setPaused(true)))),
                  at(pad, top, left, midH, const CustomerArea()),
                  at(pad, bottom - shelf, left + pad + mid, shelf, const IngredientShelf()),
                  at(pad * 2 + left, top, mid * .31, midH, const OrderTicket()),
                  at(pad * 2 + left + mid * .31 + 10, top, mid * .69 - 10, midH, const PizzaBoard()),
                  at(pad * 3 + left + mid, top - 6, right, ovenH, const OvenPanel()),
                  at(pad * 3 + left + mid, top + ovenH, right, 146, const StationStrip()),
                  at(pad * 3 + left + mid, top + ovenH + 150, right, bottom - top - ovenH - 150, const Workbench()),
                  const Positioned.fill(child: TutorialOverlay()),
                  Positioned(
                    top: 132,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: _note == null
                            ? const SizedBox.shrink()
                            : Center(
                                key: ValueKey(_note),
                                child: SketchPanel(
                                  scale: 2.4,
                                  padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 16),
                                  child: Text(_note!, style: Type.title(40)),
                                ),
                              ),
                      ),
                    ),
                  ),
                  Positioned.fill(child: FxLayer(_fx)),
                  if (view.result != null)
                    Positioned.fill(
                      child: ResultPanel(result: view.result!, session: view.session, onLeave: _leave),
                    )
                  else if (view.session.userPaused)
                    Positioned.fill(
                      child: _PausePanel(session: view.session, onLeave: _leave),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PausePanel extends ConsumerWidget {
  const _PausePanel({required this.session, required this.onLeave});
  final GameSession session;
  final void Function(String) onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(gameProvider.notifier), settings = ref.watch(settingsProvider), l = session.level;
    final home = session.mode == GameMode.story
        ? '/map'
        : session.mode == GameMode.challenge
        ? '/challenges'
        : '/';
    return Scrim(
      child: Center(
        child: SizedBox(
          width: 1100,
          child: SketchPanel(
            padding: const EdgeInsets.all(50),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Kitchen paused', style: Type.title(76, color: context.skin.tomato)),
                Text('${l.name}. ${l.focus}', textAlign: TextAlign.center, style: Type.body(34)),
                const SizedBox(height: 34),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    RoundButton(
                      icon: 'sound',
                      label: 'Sound',
                      color: settings.sound ? 'green' : 'grey',
                      size: 128,
                      onTap: () => ref.read(settingsProvider.notifier).update(settings.copyWith(sound: !settings.sound)),
                    ),
                    const SizedBox(width: 30),
                    RoundButton(
                      icon: 'music',
                      label: 'Music',
                      color: settings.music ? 'green' : 'grey',
                      size: 128,
                      onTap: () => ref.read(settingsProvider.notifier).update(settings.copyWith(music: !settings.music)),
                    ),
                    const SizedBox(width: 50),
                    SketchButton(text: 'Keep cooking', icon: 'play', color: 'green', height: 132, fontSize: 52, onTap: () => n.act((g) => g.setPaused(false))),
                  ],
                ),
                const SizedBox(height: 34),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SketchButton(text: 'Save & leave', icon: 'home', color: 'cream', onTap: () => onLeave(home)),
                    const SizedBox(width: 26),
                    if (session.rules.endless)
                      SketchButton(text: 'Close shop', icon: 'check', color: 'yellow', onTap: () => n.act((g) => g.finishDay()))
                    else
                      SketchButton(
                        text: 'Start over',
                        icon: 'undo',
                        color: 'yellow',
                        onTap: () => n.startLevel(session.level, session.mode, timeLimitMs: session.timeLimitMs),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
