import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/lifecycle/lifecycle_gate.dart';
import 'router.dart';
import 'theme.dart';

class PizzaShopApp extends ConsumerWidget {
  const PizzaShopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => LifecycleGate(
    child: MaterialApp.router(title: 'Pizza Shop', debugShowCheckedModeBanner: false, theme: gameTheme, routerConfig: ref.watch(routerProvider)),
  );
}
