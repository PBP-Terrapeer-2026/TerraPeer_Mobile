// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'garden_planning_models.dart';

GardenPlanModel _$GardenPlanModelFromJson(Map<String, dynamic> json) =>
    GardenPlanModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      status: json['status'] as String? ?? 'planning',
      locationName: json['location_name'] as String? ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      environmentProfile:
          json['environment_profile'] as Map<String, dynamic>? ?? const {},
      isDraft: json['is_draft'] as bool? ?? true,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$GardenPlanModelToJson(GardenPlanModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'status': instance.status,
      'location_name': instance.locationName,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'environment_profile': instance.environmentProfile,
      'is_draft': instance.isDraft,
      'created_at': instance.createdAt?.toIso8601String(),
    };

GardenPlanWriteModel _$GardenPlanWriteModelFromJson(
  Map<String, dynamic> json,
) => GardenPlanWriteModel(
  name: json['name'] as String,
  locationName: json['location_name'] as String,
  latitude: (json['latitude'] as num).toDouble(),
  longitude: (json['longitude'] as num).toDouble(),
  environmentProfile: json['environment_profile'] as Map<String, dynamic>?,
  isDraft: json['is_draft'] as bool?,
  status: json['status'] as String?,
);

Map<String, dynamic> _$GardenPlanWriteModelToJson(
  GardenPlanWriteModel instance,
) => <String, dynamic>{
  'name': instance.name,
  'location_name': instance.locationName,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  if (instance.environmentProfile != null)
    'environment_profile': instance.environmentProfile,
  if (instance.isDraft != null) 'is_draft': instance.isDraft,
  if (instance.status != null) 'status': instance.status,
};

GardenPlanItemModel _$GardenPlanItemModelFromJson(Map<String, dynamic> json) =>
    GardenPlanItemModel(
      id: (json['id'] as num).toInt(),
      plant: (json['plant'] as num).toInt(),
      plantName: json['plant_name'] as String,
      plantDescription: json['plant_description'] as String? ?? '',
      pot: (json['pot'] as num?)?.toInt(),
      potName: json['pot_name'] as String?,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      note: json['note'] as String? ?? '',
    );

Map<String, dynamic> _$GardenPlanItemModelToJson(
  GardenPlanItemModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'plant': instance.plant,
  'plant_name': instance.plantName,
  'plant_description': instance.plantDescription,
  'pot': instance.pot,
  'pot_name': instance.potName,
  'quantity': instance.quantity,
  'note': instance.note,
};

PotModel _$PotModelFromJson(Map<String, dynamic> json) => PotModel(
  id: (json['id'] as num?)?.toInt(),
  name: json['name'] as String,
  sizeCm: (json['size_cm'] as num).toInt(),
  material: json['material'] as String? ?? '',
  drainage: json['drainage'] as bool? ?? true,
);

Map<String, dynamic> _$PotModelToJson(PotModel instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'size_cm': instance.sizeCm,
  'material': instance.material,
  'drainage': instance.drainage,
};

PotWriteModel _$PotWriteModelFromJson(Map<String, dynamic> json) =>
    PotWriteModel(
      name: json['name'] as String,
      sizeCm: (json['size_cm'] as num).toInt(),
      material: json['material'] as String,
      drainage: json['drainage'] as bool? ?? true,
    );

Map<String, dynamic> _$PotWriteModelToJson(PotWriteModel instance) =>
    <String, dynamic>{
      'name': instance.name,
      'size_cm': instance.sizeCm,
      'material': instance.material,
      'drainage': instance.drainage,
    };

PlantRecommendationRequestModel _$PlantRecommendationRequestModelFromJson(
  Map<String, dynamic> json,
) => PlantRecommendationRequestModel(
  averageRainMm: (json['avg_rain_mm'] as num).toDouble(),
  averageTemperatureC: (json['avg_temp_c'] as num).toDouble(),
  averageRadiation: (json['avg_radiation'] as num).toDouble(),
  averageHumidity: (json['avg_humidity'] as num).toDouble(),
);

Map<String, dynamic> _$PlantRecommendationRequestModelToJson(
  PlantRecommendationRequestModel instance,
) => <String, dynamic>{
  'avg_rain_mm': instance.averageRainMm,
  'avg_temp_c': instance.averageTemperatureC,
  'avg_radiation': instance.averageRadiation,
  'avg_humidity': instance.averageHumidity,
};

PlantRecommendationResponseModel _$PlantRecommendationResponseModelFromJson(
  Map<String, dynamic> json,
) => PlantRecommendationResponseModel(
  filters: PlantRecommendationFiltersModel.fromJson(
    json['filters'] as Map<String, dynamic>,
  ),
  plants:
      (json['plants'] as List<dynamic>?)
          ?.map(
            (e) => RecommendedPlantModel.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const [],
  pot: RecommendedPotModel.fromJson(json['pot'] as Map<String, dynamic>),
);

Map<String, dynamic> _$PlantRecommendationResponseModelToJson(
  PlantRecommendationResponseModel instance,
) => <String, dynamic>{
  'filters': instance.filters,
  'plants': instance.plants,
  'pot': instance.pot,
};

PlantRecommendationFiltersModel _$PlantRecommendationFiltersModelFromJson(
  Map<String, dynamic> json,
) => PlantRecommendationFiltersModel(
  watering: json['watering'] as String? ?? '',
  sunlight: json['sunlight'] as String? ?? '',
);

Map<String, dynamic> _$PlantRecommendationFiltersModelToJson(
  PlantRecommendationFiltersModel instance,
) => <String, dynamic>{
  'watering': instance.watering,
  'sunlight': instance.sunlight,
};

RecommendedPlantModel _$RecommendedPlantModelFromJson(
  Map<String, dynamic> json,
) => RecommendedPlantModel(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  watering: json['watering'] as String? ?? '',
  sunlight: json['sunlight'] == null
      ? const []
      : const StringListConverter().fromJson(json['sunlight']),
  description: json['description'] as String? ?? '',
  imageUrl: json['image_url'] as String? ?? '',
);

Map<String, dynamic> _$RecommendedPlantModelToJson(
  RecommendedPlantModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'watering': instance.watering,
  'sunlight': const StringListConverter().toJson(instance.sunlight),
  'description': instance.description,
  'image_url': instance.imageUrl,
};

RecommendedPotModel _$RecommendedPotModelFromJson(Map<String, dynamic> json) =>
    RecommendedPotModel(
      name: json['name'] as String,
      sizeCm: (json['size_cm'] as num).toInt(),
      material: json['material'] as String? ?? '',
      drainage: json['drainage'] as bool?,
    );

Map<String, dynamic> _$RecommendedPotModelToJson(
  RecommendedPotModel instance,
) => <String, dynamic>{
  'name': instance.name,
  'size_cm': instance.sizeCm,
  'material': instance.material,
  'drainage': instance.drainage,
};
