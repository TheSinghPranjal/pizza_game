import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';

/// Saves and freezes the game when the app leaves the screen, and catches up on return.
class LifecycleGate extends ConsumerStatefulWidget {
  const LifecycleGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<LifecycleGate> createState() => _LifecycleGateState();
}

class _LifecycleGateState extends ConsumerState<LifecycleGate> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onInactive: _away, onHide: _away, onPause: _away, onResume: _back);
  }

  void _away() {
    ref.read(gameProvider.notifier).suspend();
    ref.read(audioProvider).setBackgrounded(true);
  }

  void _back() {
    ref.read(audioProvider).setBackgrounded(false);
    ref.read(gameProvider.notifier).wake();
    unawaited(ref.read(updateProvider.notifier).check());
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
