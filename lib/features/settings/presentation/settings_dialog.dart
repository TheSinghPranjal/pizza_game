import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../domain/game_settings.dart';

Future<void> showSettings(BuildContext context) => showStageDialog(context, builder: (_) => const _SettingsDialog());

class _SettingsDialog extends ConsumerStatefulWidget {
  const _SettingsDialog();
  @override
  ConsumerState<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends ConsumerState<_SettingsDialog> {
  bool _sure = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider), n = ref.read(settingsProvider.notifier);
    Widget toggle(String icon, String name, bool on, VoidCallback tap) => Column(
      children: [
        RoundButton(icon: icon, label: '$name ${on ? 'on' : 'off'}', color: on ? 'green' : 'grey', size: 150, onTap: tap),
        const SizedBox(height: 8),
        Text('$name ${on ? 'on' : 'off'}', style: Type.body(34)),
      ],
    );
    return SizedBox(
      width: 1060,
      child: SketchPanel(
        padding: const EdgeInsets.all(50),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Settings', style: Type.title(76, color: context.skin.tomato)),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                toggle('sound', 'Sounds', s.sound, () => n.update(s.copyWith(sound: !s.sound))),
                toggle('music', 'Music', s.music, () => n.update(s.copyWith(music: !s.music))),
                toggle('hand', 'Buzz', s.haptics, () => n.update(s.copyWith(haptics: !s.haptics))),
                _LookButton(look: s.look, onTap: () => n.update(s.copyWith(look: s.look.next))),
              ],
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SketchButton(
                  text: _sure ? 'Yes, erase everything' : 'Start a new game',
                  color: _sure ? 'red' : 'cream',
                  onTap: () async {
                    if (!_sure) return setState(() => _sure = true);
                    await ref.read(progressProvider.notifier).reset();
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
                const SizedBox(width: 24),
                SketchButton(
                  text: 'Licences',
                  color: 'cream',
                  onTap: () => showLicensePage(context: context, applicationName: 'Pizza Shop'),
                ),
                const SizedBox(width: 24),
                SketchButton(text: 'Done', icon: 'check', color: 'green', onTap: () => Navigator.pop(context)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Steps through auto, light and dark.
class _LookButton extends StatelessWidget {
  const _LookButton({required this.look, required this.onTap});
  final Look look;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = switch (look) {
      Look.auto => 'Auto colours',
      Look.light => 'Light mode',
      Look.dark => 'Dark mode',
    };
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        RoundButton(icon: dark ? 'moon' : 'sun', label: name, color: look == Look.auto ? 'cream' : 'yellow', size: 150, onTap: onTap),
        const SizedBox(height: 8),
        Text(name, style: Type.body(34)),
      ],
    );
  }
}
