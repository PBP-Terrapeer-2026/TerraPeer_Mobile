import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/garden_setup_remote_data_source.dart';
import '../../data/repositories/garden_setup_repository_impl.dart';
import '../providers/garden_setup_provider.dart';

class GardenSetupScope extends StatelessWidget {
  final Widget child;

  const GardenSetupScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthProvider>().session;

    return ChangeNotifierProvider<GardenSetupProvider>(
      key: ObjectKey(session),
      create: (context) {
        final api = context.read<ApiClient>();
        final remote = GardenSetupRemoteDataSource(api);
        final repository = GardenSetupRepositoryImpl(remote);

        return GardenSetupProvider(repository);
      },
      child: child,
    );
  }
}
