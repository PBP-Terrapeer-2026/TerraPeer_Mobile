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
  static const register = '/register';

  // My Plants sub-pages.
  static const myPlantsAdd = '$myPlants/add';
  static String myPlantDetail(int id) => '$myPlants/$id';
  static String myPlantEdit(int id) => '$myPlants/$id/edit';
  static String myPlantRecap(int id) => '$myPlants/$id/recap';

  /// Pages a guest (not logged in) may open. Everything else redirects
  /// to [login] and comes back after a successful login.
  static const publicRoutes = {home, login, register};
}

/// [path] keeping the `from` query of [current], so switching between the
/// login and register pages still returns the user to the page they wanted.
String withReturnPath(String path, Uri current) {
  final from = current.queryParameters['from'];
  return from == null
      ? path
      : Uri(path: path, queryParameters: {'from': from}).toString();
}
