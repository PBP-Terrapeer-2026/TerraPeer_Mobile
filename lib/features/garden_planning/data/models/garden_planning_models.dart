import 'package:json_annotation/json_annotation.dart';

part 'garden_planning_models.g.dart';

/// Read model returned by `GET /api/v1/plans/` and `GET /api/v1/plans/{id}/`.
@JsonSerializable()
class GardenPlanModel {
  final int id;
  final String name;
  @JsonKey(defaultValue: 'planning')
  final String status;
  @JsonKey(name: 'location_name', defaultValue: '')
  final String locationName;
  final double latitude;
  final double longitude;
  @JsonKey(name: 'environment_profile')
  final Map<String, dynamic> environmentProfile;
  @JsonKey(name: 'is_draft', defaultValue: true)
  final bool isDraft;
  @JsonKey(name: 'created_at')
  final DateTime? createdAt;

  const GardenPlanModel({
    required this.id,
    required this.name,
    this.status = 'planning',
    this.locationName = '',
    required this.latitude,
    required this.longitude,
    this.environmentProfile = const {},
    this.isDraft = true,
    this.createdAt,
  });

  factory GardenPlanModel.fromJson(Map<String, dynamic> json) =>
      _$GardenPlanModelFromJson(json);

  Map<String, dynamic> toJson() => _$GardenPlanModelToJson(this);
}

/// Write payload for creating or updating a plan through the DRF serializer.
@JsonSerializable(includeIfNull: false)
class GardenPlanWriteModel {
  final String name;
  @JsonKey(name: 'location_name')
  final String locationName;
  final double latitude;
  final double longitude;
  @JsonKey(name: 'environment_profile')
  final Map<String, dynamic>? environmentProfile;
  @JsonKey(name: 'is_draft')
  final bool? isDraft;
  final String? status;

  const GardenPlanWriteModel({
    required this.name,
    required this.locationName,
    required this.latitude,
    required this.longitude,
    this.environmentProfile,
    this.isDraft,
    this.status,
  });

  factory GardenPlanWriteModel.fromJson(Map<String, dynamic> json) =>
      _$GardenPlanWriteModelFromJson(json);

  Map<String, dynamic> toJson() => _$GardenPlanWriteModelToJson(this);
}

/// Plant assigned to a garden plan by the DRF plan-items endpoint.
@JsonSerializable()
class GardenPlanItemModel {
  final int id;
  final int plant;
  @JsonKey(name: 'plant_name')
  final String plantName;
  @JsonKey(name: 'plant_description', defaultValue: '')
  final String plantDescription;
  final int? pot;
  @JsonKey(name: 'pot_name')
  final String? potName;
  final int quantity;
  final String note;

  const GardenPlanItemModel({
    required this.id,
    required this.plant,
    required this.plantName,
    this.plantDescription = '',
    this.pot,
    this.potName,
    this.quantity = 1,
    this.note = '',
  });

  factory GardenPlanItemModel.fromJson(Map<String, dynamic> json) =>
      _$GardenPlanItemModelFromJson(json);

  Map<String, dynamic> toJson() => _$GardenPlanItemModelToJson(this);
}

/// Pot record returned by Django's garden planning pot endpoint.
@JsonSerializable()
class PotModel {
  final int? id;
  final String name;
  @JsonKey(name: 'size_cm')
  final int sizeCm;
  final String material;
  final bool drainage;

  const PotModel({
    this.id,
    required this.name,
    required this.sizeCm,
    required this.material,
    this.drainage = true,
  });

  factory PotModel.fromJson(Map<String, dynamic> json) =>
      _$PotModelFromJson(json);

  Map<String, dynamic> toJson() => _$PotModelToJson(this);
}

/// Create/update fields used by Django's pot form/API.
@JsonSerializable(includeIfNull: false)
class PotWriteModel {
  final String name;
  @JsonKey(name: 'size_cm')
  final int sizeCm;
  final String material;
  final bool drainage;

  const PotWriteModel({
    required this.name,
    required this.sizeCm,
    required this.material,
    this.drainage = true,
  });

  factory PotWriteModel.fromJson(Map<String, dynamic> json) =>
      _$PotWriteModelFromJson(json);

  Map<String, dynamic> toJson() => _$PotWriteModelToJson(this);
}

/// Weather profile accepted by `POST /api/v1/plant-recommendations/`.
@JsonSerializable()
class PlantRecommendationRequestModel {
  @JsonKey(name: 'avg_rain_mm')
  final double averageRainMm;
  @JsonKey(name: 'avg_temp_c')
  final double averageTemperatureC;
  @JsonKey(name: 'avg_radiation')
  final double averageRadiation;
  @JsonKey(name: 'avg_humidity')
  final double averageHumidity;

  const PlantRecommendationRequestModel({
    required this.averageRainMm,
    required this.averageTemperatureC,
    required this.averageRadiation,
    required this.averageHumidity,
  });

  factory PlantRecommendationRequestModel.fromJson(Map<String, dynamic> json) =>
      _$PlantRecommendationRequestModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$PlantRecommendationRequestModelToJson(this);
}

/// Full response from `POST /api/v1/plant-recommendations/`.
@JsonSerializable()
class PlantRecommendationResponseModel {
  final PlantRecommendationFiltersModel filters;
  final List<RecommendedPlantModel> plants;
  final RecommendedPotModel pot;

  const PlantRecommendationResponseModel({
    required this.filters,
    this.plants = const [],
    required this.pot,
  });

  factory PlantRecommendationResponseModel.fromJson(
    Map<String, dynamic> json,
  ) => _$PlantRecommendationResponseModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$PlantRecommendationResponseModelToJson(this);
}

@JsonSerializable()
class PlantRecommendationFiltersModel {
  @JsonKey(defaultValue: '')
  final String watering;
  @JsonKey(defaultValue: '')
  final String sunlight;

  const PlantRecommendationFiltersModel({
    this.watering = '',
    this.sunlight = '',
  });

  factory PlantRecommendationFiltersModel.fromJson(Map<String, dynamic> json) =>
      _$PlantRecommendationFiltersModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$PlantRecommendationFiltersModelToJson(this);
}

@JsonSerializable()
class RecommendedPlantModel {
  final int id;
  final String name;
  @JsonKey(defaultValue: '')
  final String watering;
  @StringListConverter()
  final List<String> sunlight;
  @JsonKey(defaultValue: '')
  final String description;
  @JsonKey(name: 'image_url', defaultValue: '')
  final String imageUrl;

  const RecommendedPlantModel({
    required this.id,
    required this.name,
    this.watering = '',
    this.sunlight = const [],
    this.description = '',
    this.imageUrl = '',
  });

  factory RecommendedPlantModel.fromJson(Map<String, dynamic> json) =>
      _$RecommendedPlantModelFromJson(json);

  Map<String, dynamic> toJson() => _$RecommendedPlantModelToJson(this);
}

@JsonSerializable()
class RecommendedPotModel {
  final String name;
  @JsonKey(name: 'size_cm')
  final int sizeCm;
  @JsonKey(defaultValue: '')
  final String material;
  final bool? drainage;

  const RecommendedPotModel({
    required this.name,
    required this.sizeCm,
    this.material = '',
    this.drainage,
  });

  factory RecommendedPotModel.fromJson(Map<String, dynamic> json) =>
      _$RecommendedPotModelFromJson(json);

  Map<String, dynamic> toJson() => _$RecommendedPotModelToJson(this);
}

/// The recommendation fallback returns sunlight as either a string or a list.
class StringListConverter implements JsonConverter<List<String>, dynamic> {
  const StringListConverter();

  @override
  List<String> fromJson(dynamic value) {
    if (value == null) return const [];
    if (value is List) return value.map((item) => item.toString()).toList();
    return [value.toString()];
  }

  @override
  List<String> toJson(List<String> value) => value;
}
