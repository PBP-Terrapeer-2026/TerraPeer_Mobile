import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:terrapeer_mobile/core/network/api_exception.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant.dart';
import 'package:terrapeer_mobile/features/my_plants/presentation/providers/my_plants_provider.dart';
import 'package:terrapeer_mobile/features/my_plants/presentation/providers/plant_detail_provider.dart';

import '../helpers/fake_my_plants_repository.dart';

void main() {
  late FakeMyPlantsRepository repo;
  late MyPlantsProvider list;
  late PlantDetailProvider detail;

  setUp(() async {
    repo = FakeMyPlantsRepository([samplePlant(id: 1)]);
    list = MyPlantsProvider(repo);
    await list.refresh();
    detail = PlantDetailProvider(repo, 1, list: list);
    await detail.load();
  });

  tearDown(() {
    detail.dispose();
    list.dispose();
  });

  test('loads the plant, photos and check-ins', () {
    expect(detail.state, LoadState.ready);
    expect(detail.plant!.name, 'Tomat balkon');
    expect(detail.photos, isEmpty);
    expect(detail.todaysCheckIn, isNull);
  });

  test('a missing plant shows an error', () async {
    final missing = PlantDetailProvider(repo, 404);
    await missing.load();
    expect(missing.state, LoadState.error);
    expect(missing.error, 'Not found.');
    missing.dispose();
  });

  test('check-in shows at once, then is replaced by the saved one', () async {
    repo.gate = Completer<void>();
    final pending = detail.addCheckIn(
      PlantCondition.drySoil,
      note: ' siram sore ',
    );

    expect(detail.checkIns.single.isPending, isTrue);
    expect(detail.todaysCheckIn!.condition, PlantCondition.drySoil);
    expect(detail.plant!.needsAttention, isTrue);
    expect(
      list.plants.single.latestCondition,
      PlantCondition.drySoil,
    ); // list updated too

    repo.gate!.complete();
    await pending;
    expect(detail.checkIns.single.isPending, isFalse);
    expect(detail.checkIns.single.note, 'siram sore');
    expect(detail.plant!.checkInCount, 1);
  });

  test('a refused check-in (409: already today) is rolled back', () async {
    repo.failNextWrite = const ApiException(
      statusCode: 409,
      message: 'Sudah check-in hari ini.',
    );

    await expectLater(
      detail.addCheckIn(PlantCondition.normal),
      throwsA(isA<ApiException>()),
    );

    expect(detail.checkIns, isEmpty);
    expect(detail.plant!.latestCondition, isNull);
    expect(list.plants.single.latestCondition, isNull);
  });

  test('deleting a check-in is optimistic and rolls back on failure', () async {
    await detail.addCheckIn(PlantCondition.pests);
    final id = detail.checkIns.single.id;

    repo.failNextWrite = const ApiException(message: 'Gagal.');
    await expectLater(detail.deleteCheckIn(id), throwsA(isA<ApiException>()));
    expect(detail.checkIns.single.id, id);
    expect(detail.plant!.latestCondition, PlantCondition.pests);

    await detail.deleteCheckIn(id);
    expect(detail.checkIns, isEmpty);
    expect(detail.plant!.latestCondition, isNull);
    expect(detail.plant!.checkInCount, 0);
  });

  test('changing stage saves the photo and updates the list', () async {
    await detail.changeStage(
      GrowthStage.flowering,
      samplePhotoUpload,
      caption: 'Bunga pertama',
    );

    expect(repo.calls, contains('stage:flowering'));
    expect(detail.plant!.stage, GrowthStage.flowering);
    expect(detail.photos.single.caption, 'Bunga pertama');
    expect(list.plants.single.stage, GrowthStage.flowering);
    expect(detail.busy, isFalse);
  });

  test(
    'a failed stage change leaves the stage alone and clears busy',
    () async {
      repo.failNextWrite = const ApiException(
        statusCode: 400,
        message: 'Foto tidak valid.',
      );

      await expectLater(
        detail.changeStage(GrowthStage.fruiting, samplePhotoUpload),
        throwsA(isA<ApiException>()),
      );
      expect(detail.plant!.stage, GrowthStage.growing);
      expect(detail.busy, isFalse);
    },
  );

  test('adding a photo makes it the cover', () async {
    await detail.addPhoto(samplePhotoUpload, caption: 'Daun baru');

    expect(detail.photos, hasLength(1));
    expect(detail.plant!.coverPhotoUrl, detail.photos.single.url);
    expect(detail.plant!.photoCount, 1);
  });

  test('deleting a photo is optimistic and rolls back on failure', () async {
    await detail.addPhoto(samplePhotoUpload);
    final id = detail.photos.single.id;

    repo.failNextWrite = const ApiException(message: 'Gagal.');
    await expectLater(detail.deletePhoto(id), throwsA(isA<ApiException>()));
    expect(detail.photos.single.id, id);

    await detail.deletePhoto(id);
    expect(detail.photos, isEmpty);
  });
}
