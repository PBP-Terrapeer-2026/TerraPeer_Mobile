import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'features/garden_setup/data/datasources/garden_setup_remote_data_source.dart';
import 'features/garden_setup/data/repositories/garden_setup_repository_impl.dart';
import 'features/garden_setup/domain/repositories/garden_setup_repository.dart';
import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/my_plants/data/datasources/my_plants_remote_data_source.dart';
import 'features/my_plants/data/repositories/my_plants_repository_impl.dart';
import 'features/my_plants/domain/repositories/my_plants_repository.dart';
import 'features/my_plants/presentation/photo_picker.dart';
import 'features/my_plants/presentation/providers/my_plants_provider.dart';

/// Root widget. Shared services are created in `main.dart` (or by tests)
/// and handed down with Provider, so every module reads them with
/// `context.read<ApiClient>()` / `context.watch<AuthProvider>()`.
class TerraPeerApp extends StatefulWidget {
  final ApiClient apiClient;
  final AuthProvider auth;

  /// Set to false in widget tests: Google Fonts would try to download fonts.
  final bool useGoogleFonts;

  /// Tests pass fakes; the app uses the real API and the device's camera.
  final MyPlantsRepository? myPlantsRepository;
  final PhotoPicker? photoPicker;

  const TerraPeerApp({
    super.key,
    required this.apiClient,
    required this.auth,
    this.useGoogleFonts = true,
    this.myPlantsRepository,
    this.photoPicker,
  });

  @override
  State<TerraPeerApp> createState() => _TerraPeerAppState();
}

class _TerraPeerAppState extends State<TerraPeerApp> {
  late final GoRouter _router = createAppRouter(widget.auth);
  late final MyPlantsRepository _myPlants =
      widget.myPlantsRepository ??
      MyPlantsRepositoryImpl(MyPlantsRemoteDataSource(widget.apiClient));
  late final PhotoPicker _photoPicker =
      widget.photoPicker ?? ImagePickerPhotoPicker();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: widget.apiClient),

        ChangeNotifierProvider<AuthProvider>.value(value: widget.auth),

        Provider<GardenSetupRepository>(
          create: (context) => GardenSetupRepositoryImpl(
            GardenSetupRemoteDataSource(context.read<ApiClient>()),
          ),
        ),
        Provider<MyPlantsRepository>.value(value: _myPlants),
        Provider<PhotoPicker>.value(value: _photoPicker),
        // Lives above the router so the list survives opening a plant and
        // coming back; cleared whenever a different user logs in.
        ChangeNotifierProxyProvider<AuthProvider, MyPlantsProvider>(
          create: (_) => MyPlantsProvider(_myPlants),
          update: (_, auth, list) => list!..setOwner(auth.username),
        ),
      ],
      child: MaterialApp.router(
        title: 'TerraPeer',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(useGoogleFonts: widget.useGoogleFonts),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) {
          // ignore: deprecated_member_use
          return MaterialUiCompatibilityBridge(child: child!);
        },
        routerConfig: _router,
      ),
    );
  }
}
