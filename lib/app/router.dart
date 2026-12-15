import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/home/presentation/home_screen.dart';
import '../features/progression/presentation/challenges_screen.dart';
import '../features/progression/presentation/map_screen.dart';
import '../features/restaurant/presentation/kitchen_screen.dart';
import '../features/upgrades/presentation/upgrades_screen.dart';
import 'providers.dart';

CustomTransitionPage<void> _fade(GoRouterState s, Widget child) => CustomTransitionPage(
  key: s.pageKey,
  transitionDuration: const Duration(milliseconds: 260),
  transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
  child: child,
);

final routerProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    routes: [
      GoRoute(path: '/', pageBuilder: (_, s) => _fade(s, const HomeScreen())),
      GoRoute(path: '/map', pageBuilder: (_, s) => _fade(s, const MapScreen())),
      GoRoute(path: '/upgrades', pageBuilder: (_, s) => _fade(s, const UpgradesScreen())),
      GoRoute(path: '/challenges', pageBuilder: (_, s) => _fade(s, const ChallengesScreen())),
      GoRoute(path: '/kitchen', redirect: (_, _) => ref.read(gameProvider) == null ? '/' : null, pageBuilder: (_, s) => _fade(s, const KitchenScreen())),
    ],
  ),
);
