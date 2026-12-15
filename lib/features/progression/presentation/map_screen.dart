import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../../restaurant/domain/game_session.dart';
import '../../restaurant/presentation/kitchen_shared.dart';
import '../domain/level_config.dart';
import 'day_card.dart';

/// All 100 restaurant days along a winding path.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});
  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const _gap = 210.0, _edge = 190.0;
  late final int _today = ref.read(progressProvider).data.highestDay;
  late final _scroll = ScrollController(initialScrollOffset: math.max(0, (_today - 4) * _gap));

  static const _districts = {
    1: 'First Steps',
    11: 'Busy Corner',
    21: 'Market Lane',
    36: 'Saucy Street',
    51: 'Half & Half Hill',
    66: 'Harbour Quarter',
    81: 'Grand Square',
  };

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static Offset _node(int i, double h) => Offset(_edge + i * _gap, h * .52 + math.sin(i * .82) * h * .20 + math.sin(i * .31) * h * .07);

  Future<void> _open(LevelConfig l) async {
    if (!await showDayCard(context, l) || !mounted) return;
    ref.read(gameProvider.notifier).startLevel(l, GameMode.story);
    context.go('/kitchen');
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider).data, levels = ref.read(catalogProvider).levels;
    return Scaffold(
      body: Stage(
        background: 'map',
        builder: (context, stage) => Stack(
          children: [
            Positioned.fill(
              child: ListView.builder(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                itemExtent: _gap,
                padding: const EdgeInsets.only(left: _edge - _gap / 2, right: 300),
                itemCount: levels.length,
                itemBuilder: (context, i) {
                  final l = levels[i],
                      y = _node(i, stage.height).dy,
                      open = l.number <= p.highestDay,
                      now = l.number == p.highestDay,
                      stars = p.stars[l.number] ?? 0;
                  return CustomPaint(
                    painter: _PathPainter(i, levels.length, _gap, open && l.number < p.highestDay, open),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (_districts[l.number] case final name?)
                          Positioned(
                            left: 0,
                            top: 150,
                            child: SketchPanel(
                              kind: PanelKind.wood,
                              scale: 3,
                              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                              child: Text(name, softWrap: false, style: Type.title(40)),
                            ),
                          ),
                        Positioned(
                          left: _gap / 2 - 75,
                          top: y - 78,
                          child: Pulse(
                            on: now,
                            child: Pressable(
                              label: 'Day ${l.number}, ${l.name}${open ? '' : ', locked'}',
                              onTap: open ? () => _open(l) : null,
                              child: SizedBox(
                                width: 150,
                                height: 156,
                                child: Stack(
                                  alignment: const Alignment(0, -.12),
                                  children: [
                                    Image.asset(
                                      'assets/images/ui/round_${!open
                                          ? 'grey'
                                          : now
                                          ? 'red'
                                          : stars == 3
                                          ? 'yellow'
                                          : 'green'}.webp',
                                      excludeFromSemantics: true,
                                    ),
                                    if (open)
                                      Text(
                                        '${l.number}',
                                        style: Type.title(62, color: Palette.cream).copyWith(shadows: Type.outline(Palette.ink, 3.5)),
                                      )
                                    else
                                      const GameIcon('lock', size: 64),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (stars > 0)
                          Positioned(
                            left: 0,
                            right: 0,
                            top: y + 76,
                            child: Center(child: StarRow(stars, size: 46)),
                          ),
                        if (now)
                          Positioned(
                            left: _gap / 2 - 85,
                            top: y - 270,
                            child: IgnorePointer(child: Image.asset('assets/images/characters/chef_wave.webp', height: 198, excludeFromSemantics: true)),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Positioned(
              left: 24,
              top: 18,
              child: RoundButton(icon: 'back', label: 'Back', size: 116, onTap: () => context.go('/')),
            ),
            Positioned(
              right: 24,
              top: 22,
              child: Row(
                children: [
                  IconTag(icon: 'star', text: '${p.totalStars}', height: 92),
                  const SizedBox(width: 14),
                  IconTag(icon: 'coin', text: '${p.coins}', height: 92),
                  const SizedBox(width: 14),
                  SketchButton(text: 'Upgrades', icon: 'upgrade', color: 'yellow', onTap: () => context.go('/upgrades')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws each node's half of the trail to its neighbours.
class _PathPainter extends CustomPainter {
  const _PathPainter(this.i, this.count, this.gap, this.nextOpen, this.open);
  final int i;
  final int count;
  final double gap;
  final bool nextOpen;
  final bool open;

  @override
  void paint(Canvas canvas, Size s) {
    double y(double k) => _MapScreenState._node(0, s.height).dy - 0 + (math.sin(k * .82) * s.height * .20 + math.sin(k * .31) * s.height * .07);
    for (final (from, to, on) in [(-.5, 0.0, open), (0.0, .5, nextOpen)]) {
      if (i + from < 0 || i + to > count - 1) continue;
      final path = Path()..moveTo(gap / 2 + from * gap, y(i + from));
      for (var t = from + .05; t <= to + .001; t += .05) {
        path.lineTo(gap / 2 + t * gap, y(i + t));
      }
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt;
      canvas
        ..drawPath(
          path,
          line
            ..strokeWidth = 46
            ..color = Palette.ink.withValues(alpha: .55),
        )
        ..drawPath(
          path,
          line
            ..strokeWidth = 36
            ..color = on ? const Color(0xFFF3D9A0) : const Color(0xFFD8CFB8),
        );
    }
  }

  @override
  bool shouldRepaint(_PathPainter o) => o.open != open || o.nextOpen != nextOpen;
}
