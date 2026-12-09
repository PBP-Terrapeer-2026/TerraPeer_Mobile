import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/widgets.dart' show GlobalKey, NavigatorState;

import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/garden_setup/presentation/pages/growing_space_form_page.dart';
import '../../features/garden_setup/presentation/pages/growing_space_detail_page.dart';
import '../../features/garden_planning/presentation/pages/garden_plan_detail_page.dart';
import '../../features/my_plants/presentation/my_plants_routes.dart';
import '../widgets/app_shell.dart';
import 'app_destinations.dart';
import 'app_routes.dart';
import 'page_transitions.dart';

export 'page_transitions.dart' show fadeTransitionPage;

/// Builds the app router.
///
/// * Every top-level page lives inside [AppShell] (app bar + drawer / rail).
/// * Guests may only open [AppRoutes.publicRoutes]; any other page sends them
///   to the login page and back to where they wanted to go after logging in.
/// * The router listens to [auth], so logging in or out (or an expired token)
///   moves the user automatically.
///
/// Sub-pages either nest under their module's [GoRoute] (Garden Planning's
/// plan detail) or are full-screen routes outside the shell with their own
/// back button (My Plants' detail and form, see `myPlantsRoutes`).
GoRouter createAppRouter(AuthProvider auth) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.home,
    refreshListenable: auth,
    redirect: (context, state) => authRedirect(
      status: auth.status,
      location: state.matchedLocation,
      fullUri: state.uri,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) =>
            fadeTransitionPage(state: state, child: const LoginPage()),
      ),
      GoRoute(
        path: AppRoutes.register,
        pageBuilder: (context, state) =>
            fadeTransitionPage(state: state, child: const RegisterPage()),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          for (final destination in allDestinations)
            GoRoute(
              path: destination.path,
              pageBuilder: (context, state) => fadeTransitionPage(
                state: state,
                child: destination.builder(context),
              ),
              routes: [
                // Garden Setup routes
                if (destination.path == AppRoutes.gardenSetup) ...[
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const GrowingSpaceFormPage(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => GrowingSpaceDetailPage(
                      spaceId:
                          int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) => GrowingSpaceFormPage(
                          spaceId:
                              int.tryParse(state.pathParameters['id'] ?? '') ??
                              0,
                        ),
                      ),
                    ],
                  ),
                ],

                // Garden Planning routes
                if (destination.path == AppRoutes.gardenPlanning)
                  GoRoute(
                    path: 'plans/:id',
                    pageBuilder: (context, state) => fadeTransitionPage(
                      state: state,
                      child: GardenPlanDetailPage(
                        planId: int.parse(state.pathParameters['id']!),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
      // Full-screen module sub-pages (own app bar with a back button).
      ...myPlantsRoutes,
    ],
  );
}

/// Pure redirect rule, kept separate so it can be unit-tested.
String? authRedirect({
  required AuthStatus status,
  required String location,
  required Uri fullUri,
}) {
  if (status == AuthStatus.unknown) return null;

  final isLoginPage =
      location == AppRoutes.login || location == AppRoutes.register;
  final isPublic = AppRoutes.publicRoutes.contains(location);

  if (status == AuthStatus.guest && !isPublic) {
    return Uri(
      path: AppRoutes.login,
      queryParameters: {'from': fullUri.toString()},
    ).toString();
  }
  if (status == AuthStatus.authenticated && isLoginPage) {
    final from = fullUri.queryParameters['from'];
    // Only follow in-app paths, never an external URL.
    return (from != null && from.startsWith('/') && !from.startsWith('//'))
        ? from
        : AppRoutes.home;
  }
  return null;
}
