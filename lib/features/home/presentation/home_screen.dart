import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../../restaurant/domain/game_session.dart';
import '../../restaurant/presentation/kitchen_shared.dart';
import '../../settings/presentation/settings_dialog.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late bool _saved = ref.read(saveProvider).loadSession() != null;

  @override
  void initState() {
    super.initState();
    ref.read(audioProvider).music('menu');
  }

  static const _kitchenArt = [
    'background/kitchen',
    'equipment/oven',
    'equipment/chopping_board',
    'equipment/grater',
    'equipment/pan',
    'ui/panel_paper',
    'ui/panel_cream',
    'ui/panel_wood',
    'ui/ticket',
    'ui/bubble',
    'ui/round_cream',
    'ui/round_yellow',
    'ui/btn_green',
    'ui/btn_cream',
    'ui/btn_yellow',
    'icons/pause',
    'icons/coin',
    'icons/people',
    'icons/star_empty',
  ];
  bool _warmed = false;

  /// Decodes the kitchen while the menu is up, so it opens fully drawn.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_warmed) return;
    _warmed = true;
    for (final a in _kitchenArt) {
      unawaited(precacheImage(AssetImage('assets/images/$a.webp'), context));
    }
  }

  /// A new day replaces a saved one, so check first.
  Future<bool> _mayReplace() async {
    if (!_saved) return true;
    final ok =
        await showStageDialog<bool>(
          context,
          builder: (context) => SizedBox(
            width: 1000,
            child: SketchPanel(
              padding: const EdgeInsets.all(50),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('You have a day in progress', style: Type.title(60, color: context.skin.tomato)),
                  Text('Starting something new will close it.', style: Type.body(36)),
                  const SizedBox(height: 34),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SketchButton(text: 'Go back', color: 'green', height: 118, onTap: () => Navigator.pop(context, false)),
                      const SizedBox(width: 24),
                      SketchButton(text: 'Start new', color: 'cream', height: 118, onTap: () => Navigator.pop(context, true)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ) ??
        false;
    if (ok) {
      await ref.read(saveProvider).clearSession();
      if (mounted) setState(() => _saved = false);
    }
    return ok && mounted;
  }

  Future<void> _mode(GameMode mode) async {
    if (!await _mayReplace()) return;
    ref.read(gameProvider.notifier).startMode(mode);
    if (mounted) context.go('/kitchen');
  }

  Future<void> _time() async {
    if (!await _mayReplace() || !mounted) return;
    final pick = await showStageDialog<(int, int)>(context, builder: (_) => const _TimeSetup());
    if (pick == null || !mounted) return;
    ref.read(gameProvider.notifier).startMode(GameMode.timeChallenge, orders: pick.$1, timeLimitMs: pick.$1 * pick.$2 * 1000);
    context.go('/kitchen');
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider).data;
    return Scaffold(
      body: Stage(
        background: 'home',
        alignment: Alignment.centerRight,
        builder: (context, stage) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: stage.width * .05,
              top: 24,
              width: 900,
              child: Image.asset('assets/images/ui/logo.webp', semanticLabel: 'Pizza Shop. Cook, prepare, serve.'),
            ),
            // Reaches past the safe area so the chef always stands on the screen's edge.
            Positioned(left: 10, bottom: -80, child: Image.asset('assets/images/characters/chef_wave.webp', height: 570, excludeFromSemantics: true)),
            Positioned(
              left: stage.width * .05 + 330,
              top: 420,
              width: 620,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_saved) ...[
                    Pulse(
                      amount: .03,
                      child: SketchButton(
                        text: 'Continue',
                        icon: 'play',
                        color: 'green',
                        height: 140,
                        fontSize: 60,
                        onTap: () {
                          if (ref.read(gameProvider.notifier).restore()) context.go('/kitchen');
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  SketchButton(
                    text: 'Day ${p.highestDay}',
                    icon: 'bell',
                    height: 140,
                    fontSize: 60,
                    onTap: () async {
                      if (await _mayReplace() && context.mounted) context.go('/map');
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SketchButton(text: 'Relaxed', icon: 'relax', color: 'yellow', height: 112, onTap: () => _mode(GameMode.relaxed)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SketchButton(text: 'Free cook', icon: 'wand', color: 'yellow', height: 112, onTap: () => _mode(GameMode.freeCooking)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SketchButton(text: 'Timed', icon: 'clock', color: 'blue', height: 112, onTap: _time),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SketchButton(
                          text: 'Challenges',
                          icon: 'trophy',
                          color: 'blue',
                          height: 112,
                          onTap: () async {
                            if (await _mayReplace() && context.mounted) context.go('/challenges');
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              right: 20,
              top: 20,
              child: Row(
                children: [
                  IconTag(icon: 'xp', text: 'Chef ${p.chefLevel}', height: 88),
                  const SizedBox(width: 12),
                  IconTag(icon: 'heart', text: '${p.reputation}', height: 88),
                  const SizedBox(width: 12),
                  IconTag(icon: 'coin', text: '${p.coins}', height: 88),
                  const SizedBox(width: 12),
                  RoundButton(icon: 'settings', label: 'Settings', onTap: () => showSettings(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeSetup extends StatefulWidget {
  const _TimeSetup();
  @override
  State<_TimeSetup> createState() => _TimeSetupState();
}

class _TimeSetupState extends State<_TimeSetup> {
  int _orders = 5, _pace = 75;

  @override
  Widget build(BuildContext context) {
    Widget option(String text, bool on, VoidCallback tap) => Padding(
      padding: const EdgeInsets.all(8),
      child: SketchButton(text: text, color: on ? 'yellow' : 'cream', height: 112, onTap: () => setState(tap)),
    );
    final total = _orders * _pace;
    return SizedBox(
      width: 1140,
      child: SketchPanel(
        padding: const EdgeInsets.all(46),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Time Challenge', style: Type.title(72, color: context.skin.tomato)),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final n in const [3, 5, 8]) option('$n orders', _orders == n, () => _orders = n),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (name, s) in const [('Gentle', 100), ('Brisk', 75), ('Fast', 55)]) option(name, _pace == s, () => _pace = s),
              ],
            ),
            const SizedBox(height: 10),
            Text('Serve $_orders orders in ${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}', style: Type.body(40)),
            const SizedBox(height: 22),
            SketchButton(
              text: 'Start the clock',
              icon: 'clock',
              color: 'green',
              height: 128,
              fontSize: 50,
              onTap: () => Navigator.pop(context, (_orders, _pace)),
            ),
          ],
        ),
      ),
    );
  }
}
