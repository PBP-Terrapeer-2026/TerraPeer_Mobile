import 'package:flutter/material.dart';

import 'garden_setup_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/growing_space.dart';
import 'growing_space_labels.dart';

class GrowingSpaceCard extends StatelessWidget {
  final GrowingSpace space;
  final VoidCallback onTap;

  const GrowingSpaceCard({super.key, required this.space, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final indoor = space.environment == 'indoor';

    final type = space.spaceType == 'other'
        ? space.otherSpaceType
        : GrowingSpaceLabels.spaceTypes[space.spaceType] ?? space.spaceType;

    final location = [
      space.city,
      space.region,
    ].where((value) => value.isNotEmpty).join(', ');

    final icon = indoor
        ? Icons.home_outlined
        : space.spaceType == 'rooftop'
        ? Icons.cloud_outlined
        : Icons.wb_sunny_outlined;

    final accent = indoor
        ? GardenSetupStyles.indoorTint
        : space.spaceType == 'rooftop'
        ? GardenSetupStyles.greenTint
        : GardenSetupStyles.outdoorTint;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: AppColors.ink, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          space.name,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: AppColors.muted,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                location,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  _SpaceTag(
                    label: '$type · ${indoor ? 'Indoor' : 'Outdoor'}',
                    background: accent,
                  ),
                  _SpaceTag(
                    icon: Icons.wb_sunny_outlined,
                    label: '${space.sunlightRange} jam',
                  ),
                  _SpaceTag(
                    icon: Icons.water_drop_outlined,
                    label:
                        GrowingSpaceLabels.rainAccesses[space.rainAccess] ??
                        space.rainAccess,
                  ),
                  _SpaceTag(
                    icon: Icons.inventory_2_outlined,
                    label: '${space.potCapacity} pot',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpaceTag extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color background;

  const _SpaceTag({
    required this.label,
    this.icon,
    this.background = GardenSetupStyles.neutralTint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: AppColors.muted),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
