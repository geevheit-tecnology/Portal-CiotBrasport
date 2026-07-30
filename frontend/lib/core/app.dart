import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/login_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/logs/logs_page.dart';
import '../features/tac/tac_page.dart';
import '../features/trips/ciot_history_page.dart';
import '../features/trips/trips_page.dart';
import 'state.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: tokenNotifier,
    redirect: (context, state) {
      final token = tokenNotifier.value;
      final loggingIn = state.matchedLocation == '/login';
      if (token == null && !loggingIn) return '/login';
      if (token != null && loggingIn) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      ShellRoute(
        builder: (context, state, child) => PortalShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(path: '/tacs', builder: (context, state) => const TacPage()),
          GoRoute(
            path: '/trips',
            builder: (context, state) => const TripsPage(),
          ),
          GoRoute(
            path: '/ciots',
            builder: (context, state) => const CiotHistoryPage(),
          ),
          GoRoute(path: '/logs', builder: (context, state) => const LogsPage()),
        ],
      ),
    ],
  );
});

class PortalCiotApp extends ConsumerWidget {
  const PortalCiotApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, child) {
        return MaterialApp.router(
          title: 'Portal CIOT TAC Agregado',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xff1b3f8a),
            ),
            scaffoldBackgroundColor: const Color(0xfff0f4f8),
            navigationRailTheme: const NavigationRailThemeData(
              backgroundColor: Color(0xff08274d),
              indicatorColor: Color(0xff1b5edb),
              selectedIconTheme: IconThemeData(color: Colors.white),
              unselectedIconTheme: IconThemeData(color: Color(0xffb8c7dd)),
              selectedLabelTextStyle: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
              unselectedLabelTextStyle: TextStyle(color: Color(0xffd9e3f2)),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xfff8fbff),
              surfaceTintColor: Colors.transparent,
              centerTitle: false,
            ),
            cardTheme: CardThemeData(
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: const BorderSide(color: Color(0xffe2e8f3)),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xffd6dfec)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xffd6dfec)),
              ),
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xff78d8c6),
              brightness: Brightness.dark,
            ),
            cardTheme: CardThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            useMaterial3: true,
          ),
          routerConfig: ref.watch(routerProvider),
        );
      },
    );
  }
}

class PortalShell extends ConsumerWidget {
  const PortalShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final paths = ['/', '/tacs', '/trips', '/ciots', '/logs'];
    final index = paths.indexOf(location).clamp(0, paths.length - 1);
    final destinations = [
      const NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Dashboard',
      ),
      const NavigationDestination(
        icon: Icon(Icons.badge_outlined),
        selectedIcon: Icon(Icons.badge),
        label: 'TAC',
      ),
      const NavigationDestination(
        icon: Icon(Icons.assignment_add),
        selectedIcon: Icon(Icons.assignment_turned_in),
        label: 'Novo CIOT',
      ),
      const NavigationDestination(
        icon: Icon(Icons.manage_search_outlined),
        selectedIcon: Icon(Icons.manage_search),
        label: 'Historico',
      ),
      const NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined),
        selectedIcon: Icon(Icons.receipt_long),
        label: 'Logs',
      ),
    ];

    final content = Scaffold(
      appBar: AppBar(
        title: const Text(
          'Portal CIOT TAC Agregado',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Alternar tema',
            icon: const Icon(Icons.contrast),
            onPressed: toggleThemeMode,
          ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () {
              tokenNotifier.value = null;
              context.go('/login');
            },
          ),
        ],
      ),
      body: child,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              destinations: destinations,
              selectedIndex: index,
              onDestinationSelected: (value) => context.go(paths[value]),
            ),
    );
    if (!wide) return content;
    return Scaffold(
      body: Row(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xff08274d), Color(0xff061b38)],
              ),
            ),
            child: NavigationRail(
              extended: true,
              minExtendedWidth: 230,
              selectedIndex: index,
              leading: const Padding(
                padding: EdgeInsets.only(top: 18, bottom: 18),
                child: _PortalMark(),
              ),
              onDestinationSelected: (value) => context.go(paths[value]),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: Text('Dashboard'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.badge_outlined),
                  selectedIcon: Icon(Icons.badge),
                  label: Text('TAC'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.assignment_add),
                  selectedIcon: Icon(Icons.assignment_turned_in),
                  label: Text('Novo CIOT'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.manage_search_outlined),
                  selectedIcon: Icon(Icons.manage_search),
                  label: Text('Historico CIOT'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long),
                  label: Text('Logs'),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: content),
        ],
      ),
    );
  }
}

class _PortalMark extends StatelessWidget {
  const _PortalMark();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.local_shipping, color: Color(0xff1b3f8a)),
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'PORTAL',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
              Text(
                'CIOT',
                style: TextStyle(
                  color: Color(0xff60a5fa),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
