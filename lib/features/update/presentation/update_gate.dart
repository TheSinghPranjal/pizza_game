import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../domain/update_rule.dart';

/// Covers every screen when this version is too old. Waits for an open kitchen to close,
/// so a day is never cut off.
class UpdateGate extends ConsumerWidget {
  const UpdateGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rule = ref.watch(updateProvider), cooking = ref.watch(gameProvider.select((g) => g != null));
    final blocked = rule != null && !cooking;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Kept in place so nothing is lost if the rule is lifted.
        ExcludeSemantics(
          excluding: blocked,
          child: ExcludeFocus(
            excluding: blocked,
            child: TickerMode(enabled: !blocked, child: child),
          ),
        ),
        if (blocked) UpdateScreen(rule: rule),
      ],
    );
  }
}

class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key, required this.rule});
  final UpdateRule rule;

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  bool _failed = false;

  Future<void> _open() async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(widget.rule.storeUrl), mode: LaunchMode.externalApplication);
    } catch (_) {
      // Reported on screen below.
    }
    if (mounted) setState(() => _failed = !ok);
  }

  @override
  Widget build(BuildContext context) => Material(
    child: Stage(
      background: 'home',
      alignment: Alignment.centerRight,
      builder: (context, _) => Center(
        child: SizedBox(
          width: 1300,
          child: SketchPanel(
            padding: const EdgeInsets.all(54),
            child: Row(
              children: [
                Image.asset('assets/images/characters/chef_cheer.webp', height: 520, excludeFromSemantics: true),
                const SizedBox(width: 40),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Time for an update!', style: Type.title(80, color: context.skin.tomato)),
                      const SizedBox(height: 18),
                      Text('Chef Bruno has a newer kitchen ready. Ask a grown-up to help you get it.', style: Type.body(38)),
                      const SizedBox(height: 14),
                      Text(
                        _failed ? 'The store did not open. Open it yourself and look for Pizza Shop.' : 'Your coins and stars are safe.',
                        style: Type.body(32, color: context.skin.inkSoft),
                      ),
                      const SizedBox(height: 34),
                      SketchButton(text: 'Update', icon: 'upgrade', color: 'green', height: 132, fontSize: 56, onTap: _open),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
