import '../../../../core/network/api_client.dart';
import '../models/garden_planning_models.dart';

/// DRF calls used by the Garden Planning feature.
class GardenPlanningRemoteDataSource {
  final ApiClient _api;

  const GardenPlanningRemoteDataSource(this._api);

  Future<List<GardenPlanModel>> getPlans() async {
    final data = await _api.get('/plans/');
    if (data is! List) throw const FormatException('Invalid plans response');
    return data
        .whereType<Map<String, dynamic>>()
        .map(GardenPlanModel.fromJson)
        .toList();
  }

  Future<GardenPlanModel> createPlan(GardenPlanWriteModel plan) async {
    final data = await _api.post('/plans/', body: plan.toJson());
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid plan response');
    }
    return GardenPlanModel.fromJson(data);
  }

  Future<GardenPlanModel> getPlan(int id) async {
    final data = await _api.get('/plans/$id/');
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid plan response');
    }
    return GardenPlanModel.fromJson(data);
  }

  Future<GardenPlanModel> updatePlan(int id, GardenPlanWriteModel plan) async {
    final data = await _api.patch('/plans/$id/', body: plan.toJson());
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid plan response');
    }
    return GardenPlanModel.fromJson(data);
  }

  Future<void> deletePlan(int id) async {
    await _api.delete('/plans/$id/');
  }

  Future<List<PotModel>> getPots() async {
    final data = await _api.get('/pots/');
    if (data is! List) throw const FormatException('Invalid pots response');
    return data
        .whereType<Map<String, dynamic>>()
        .map(PotModel.fromJson)
        .toList();
  }

  Future<PotModel> createPot(PotWriteModel pot) async {
    final data = await _api.post('/pots/', body: pot.toJson());
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid pot response');
    }
    return PotModel.fromJson(data);
  }

  Future<List<GardenPlanItemModel>> getPlanItems(int planId) async {
    final data = await _api.get('/plans/$planId/items/');
    if (data is! List) {
      throw const FormatException('Invalid plan items response');
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(GardenPlanItemModel.fromJson)
        .toList();
  }

  Future<void> addPlantToPlan({
    required int planId,
    required int plantId,
    int? potId,
  }) async {
    await _api.post(
      '/plans/$planId/items/',
      body: {'plant': plantId, 'pot': potId, 'quantity': 1, 'note': ''},
    );
  }

  Future<GardenPlanItemModel> updatePlanItem({
    required int planId,
    required int itemId,
    required Map<String, dynamic> changes,
  }) async {
    final data = await _api.patch(
      '/plans/$planId/items/$itemId/',
      body: changes,
    );
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid plan item response');
    }
    return GardenPlanItemModel.fromJson(data);
  }

  Future<void> deletePlanItem({
    required int planId,
    required int itemId,
  }) async {
    await _api.delete('/plans/$planId/items/$itemId/');
  }

  Future<PlantRecommendationResponseModel> getRecommendations(
    PlantRecommendationRequestModel weather,
  ) async {
    final data = await _api.post(
      '/plant-recommendations/',
      body: weather.toJson(),
    );
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid recommendation response');
    }
    return PlantRecommendationResponseModel.fromJson(data);
  }
}
