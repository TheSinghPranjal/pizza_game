import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../ingredients/domain/ingredient.dart';
import '../domain/game_session.dart';
import '../domain/tutorial.dart';
import 'kitchen_shared.dart';

/// Chef Bruno's guidance: one sentence, a pointing paw, and a way to skip.
class TutorialOverlay extends ConsumerStatefulWidget {
  const TutorialOverlay({super.key});
  @override
  ConsumerState<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends ConsumerState<TutorialOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Offset? _at;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Redirects a target that is hidden behind another step, such as a closed station.
  String _resolve(String target) {
    if (target.startsWith('bowl:') && ref.read(selectedIngredientProvider) == target.substring(5)) return 'board';
    final station = ref.read(stationProvider);
    if (target.startsWith('raw:')) {
      final s = ref.read(catalogProvider).ingredient(target.substring(4)).prep.station;
      if (s != station) return 'station:${s.name}';
    }
    if (target.startsWith('dough') && station != StationId.dough) return 'station:dough';
    return target;
  }

  void _locate(String target) {
    final ctx = ref.read(targetKeysProvider).find(target)?.currentContext, me = context.findRenderObject();
    final box = ctx?.findRenderObject();
    Offset? at;
    if (box is RenderBox && box.attached && box.hasSize && me is RenderBox) at = me.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
    if (at != _at && mounted && (at == null || _at == null || (at - _at!).distance > 2)) setState(() => _at = at);
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(gameProvider), progress = ref.watch(progressProvider).data;
    ref
      ..watch(selectedIngredientProvider)
      ..watch(stationProvider);
    if (view == null || view.session.mode != GameMode.story || progress.tutorialSkipped || view.result != null) return const SizedBox.shrink();
    final day = view.session.level.number, steps = Tutorial.days[day];
    if (steps == null) return const SizedBox.shrink();
    final step = Tutorial.current(view.game, progress.tutorialSteps), notifier = ref.read(progressProvider.notifier);
    final passed = [for (final s in steps.takeWhile((s) => s != step)) Tutorial.key(day, s)].where((k) => !progress.tutorialSteps.contains(k)).toList();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final k in passed) {
        notifier.finishTutorialStep(k);
      }
      if (step != null) _locate(_resolve(step.target));
    });
    if (step == null) return const SizedBox.shrink();
    return Stack(
      children: [
        if (_at != null)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            left: _at!.dx - 30,
            top: _at!.dy - 6,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, child) => Transform.translate(offset: Offset(0, math.sin(_c.value * math.pi / 2) * 26), child: child),
                child: const GameIcon('hand', size: 130),
              ),
            ),
          ),
        // Early days leave this strip of the status bar free, so nothing is covered.
        Positioned(
          left: 800,
          right: 12,
          top: 6,
          height: 116,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: SketchPanel(
              scale: 2.2,
              padding: const EdgeInsets.fromLTRB(14, 8, 18, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/characters/chef_point.webp', height: 98, excludeFromSemantics: true),
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Text(step.text, maxLines: 2, style: Type.body(33)),
                  ),
                  const SizedBox(width: 16),
                  SketchButton(text: 'Skip', color: 'cream', height: 84, fontSize: 32, onTap: notifier.skipTutorial),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
