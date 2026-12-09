import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/router/page_transitions.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/repositories/my_plants_repository.dart';
import 'pages/plant_detail_page.dart';
import 'pages/plant_form_page.dart';
import 'pages/plant_recap_page.dart';
import 'providers/my_plants_provider.dart';
import 'providers/plant_detail_provider.dart';

/// Full-screen My Plants sub-pages. `add` comes before `:id` so it is never
/// read as a plant id.
final List<RouteBase> myPlantsRoutes = [
  GoRoute(
    path: AppRoutes.myPlantsAdd,
    pageBuilder: (context, state) =>
        fadeTransitionPage(state: state, child: const PlantFormPage()),
  ),
  GoRoute(
    path: '${AppRoutes.myPlants}/:id',
    pageBuilder: (context, state) => fadeTransitionPage(
      state: state,
      child: _withPlantId(state, (id) {
        return ChangeNotifierProvider(
          create: (context) => PlantDetailProvider(
            context.read<MyPlantsRepository>(),
            id,
            list: context.read<MyPlantsProvider>(),
          )..load(),
          child: const PlantDetailPage(),
        );
      }),
    ),
    routes: [
      GoRoute(
        path: 'edit',
        pageBuilder: (context, state) => fadeTransitionPage(
          state: state,
          child: _withPlantId(state, (id) => PlantFormPage(plantId: id)),
        ),
      ),
      GoRoute(
        path: 'recap',
        pageBuilder: (context, state) => fadeTransitionPage(
          state: state,
          child: _withPlantId(state, (id) => PlantRecapPage(plantId: id)),
        ),
      ),
    ],
  ),
];

Widget _withPlantId(GoRouterState state, Widget Function(int id) builder) {
  final id = int.tryParse(state.pathParameters['id'] ?? '');
  if (id == null || id < 1) return const _PlantNotFound();
  return builder(id);
}

class _PlantNotFound extends StatelessWidget {
  const _PlantNotFound();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const MyPlantsBackButton(),
        title: const Text('My Plants'),
      ),
      body: const EmptyView(
        icon: Icons.search_off,
        message: 'Tanaman tidak ditemukan.',
      ),
    );
  }
}

/// Back button that still works when the page was opened directly (deep
/// link, refresh on web) and there is nothing to pop.
class MyPlantsBackButton extends StatelessWidget {
  final String fallback;

  const MyPlantsBackButton({super.key, this.fallback = AppRoutes.myPlants});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Kembali',
      icon: const Icon(Icons.arrow_back),
      onPressed: () => context.canPop() ? context.pop() : context.go(fallback),
    );
  }
}
