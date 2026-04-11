import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/responsive_scaffold.dart';
import '../../../home/presentation/screens/home_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';

class NavigationShellScreen extends StatelessWidget {
  const NavigationShellScreen({required this.child, super.key});

  final Widget child;

  static const _routes = [HomeScreen.routePath, SettingsScreen.routePath];

  int _locationToIndex(String location) {
    final index = _routes.indexWhere(
      (route) => location == route || location.startsWith('$route/'),
    );

    return index == -1 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = _locationToIndex(location);

    return ResponsiveScaffold(
      currentIndex: currentIndex,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.grid_view_rounded),
          selectedIcon: Icon(Icons.grid_view_rounded),
          label: 'Codes',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_rounded),
          selectedIcon: Icon(Icons.settings_rounded),
          label: 'Settings',
        ),
      ],
      onDestinationSelected: (index) => context.go(_routes[index]),
      body: child,
    );
  }
}
