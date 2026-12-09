import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/authenticated_image.dart';
import '../../domain/entities/plant.dart';
import '../my_plants_icons.dart';

/// The plant's newest photo, or its stage icon when it has no photo yet.
class PlantThumbnail extends StatelessWidget {
  final Plant plant;
  final double size;
  final double radius;

  const PlantThumbnail({
    super.key,
    required this.plant,
    this.size = 64,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final url = plant.coverPhotoUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: size,
        child: url == null
            ? ColoredBox(
                color: AppColors.paper,
                child: Icon(
                  plant.stage.icon,
                  color: AppColors.primary,
                  size: size * 0.45,
                ),
              )
            : AuthenticatedImage(url: url, semanticLabel: 'Foto ${plant.name}'),
      ),
    );
  }
}
