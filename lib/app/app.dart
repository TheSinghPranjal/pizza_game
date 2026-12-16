import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/lifecycle/lifecycle_gate.dart';
import '../features/settings/domain/game_settings.dart';
import '../features/update/presentation/update_gate.dart';
import 'providers.dart';
import 'router.dart';
import 'theme.dart';

class PizzaShopApp extends ConsumerWidget {
  const PizzaShopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => LifecycleGate(
    child: MaterialApp.router(
      title: 'Pizza Shop',
      debugShowCheckedModeBanner: false,
      theme: gameTheme,
      darkTheme: gameDarkTheme,
      themeMode: switch (ref.watch(settingsProvider.select((s) => s.look))) {
        Look.auto => ThemeMode.system,
        Look.light => ThemeMode.light,
        Look.dark => ThemeMode.dark,
      },
      builder: (_, child) => UpdateGate(child: child!),
      routerConfig: ref.watch(routerProvider),
    ),
  );
}
