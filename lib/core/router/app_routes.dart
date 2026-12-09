/// Route paths. Always navigate with these constants, e.g.
/// `context.go(AppRoutes.myPlants)`, never with string literals.
class AppRoutes {
  AppRoutes._();

  static const home = '/';
  static const gardenSetup = '/garden-setup';
  static const gardenPlanning = '/garden-planning';
  static String gardenPlanDetail(int id) => '$gardenPlanning/plans/$id';
  static const myPlants = '/my-plants';
  static const plantCare = '/plant-care';
  static const gardenJournal = '/garden-journal';
  static const login = '/login';

  /// Pages a guest (not logged in) may open. Everything else redirects
  /// to [login] and comes back after a successful login.
  static const publicRoutes = {home, login};
}
