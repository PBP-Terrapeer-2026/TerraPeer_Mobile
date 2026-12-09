import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/repositories/garden_setup_repository.dart';
import '../providers/garden_setup_provider.dart';

class GardenSetupScope extends StatelessWidget {
  final Widget child;

  const GardenSetupScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthProvider>().session;

    return ChangeNotifierProvider<GardenSetupProvider>(
      key: ObjectKey(session),
      create: (context) =>
          GardenSetupProvider(context.read<GardenSetupRepository>()),
      child: child,
    );
  }
}
