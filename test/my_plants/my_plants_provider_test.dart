import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:terrapeer_mobile/core/network/api_exception.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant_query.dart';
import 'package:terrapeer_mobile/features/my_plants/presentation/providers/my_plants_provider.dart';

import '../helpers/fake_my_plants_repository.dart';

void main() {
  late FakeMyPlantsRepository repo;
  late MyPlantsProvider provider;

  setUp(() {
    repo = FakeMyPlantsRepository([
      samplePlant(id: 1, name: 'Tomat'),
      samplePlant(
        id: 2,
        name: 'Cabai',
        species: 'Chili pepper',
        condition: PlantCondition.pests,
      ),
      samplePlant(
        id: 3,
        name: 'Selada',
        species: 'Lettuce',
        stage: GrowthStage.finished,
      ),
    ]);
    provider = MyPlantsProvider(
      repo,
      searchDebounce: const Duration(milliseconds: 10),
    );
  });

  tearDown(() => provider.dispose());

  test('loads plants and stats once', () async {
    await provider.ensureLoaded();
    await provider.ensureLoaded();

    expect(provider.state, LoadState.ready);
    expect(provider.plants.map((p) => p.name), ['Tomat', 'Cabai', 'Selada']);
    expect(provider.stats.total, 3);
    expect(provider.stats.needsAttention, 1);
    expect(provider.stats.finished, 1);
    expect(repo.queries, hasLength(1));
  });

  test('a failed first load shows an error; retry recovers', () async {
    repo.failReads = const ApiException(message: 'Server mati.');
    await provider.refresh();
    expect(provider.state, LoadState.error);
    expect(provider.error, 'Server mati.');

    repo.failReads = null;
    await provider.refresh();
    expect(provider.state, LoadState.ready);
    expect(provider.error, isNull);
  });

  test('a failed refresh keeps the list and reports the error', () async {
    await provider.refresh();
    repo.failReads = const ApiException(message: 'Offline.');
    await provider.refresh();

    expect(provider.state, LoadState.ready);
    expect(provider.plants, hasLength(3));
    expect(provider.error, 'Offline.');
  });

  test('search is debounced: only the last text is sent', () async {
    await provider.refresh();
    provider.search('t');
    provider.search('to');
    provider.search('tom');
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(repo.queries.map((q) => q.search), ['', 'tom']);
    expect(provider.plants.map((p) => p.name), ['Tomat']);
  });

  test('filters go to the server and can be cleared', () async {
    await provider.applyQuery(const PlantQuery(health: HealthFilter.attention));
    expect(provider.plants.map((p) => p.name), ['Cabai']);
    expect(provider.query.hasFilters, isTrue);

    await provider.clearFilters();
    expect(provider.plants, hasLength(3));
    expect(provider.query.hasFilters, isFalse);
  });

  test('a slow older response never overwrites a newer one', () async {
    await provider.refresh();
    repo.failReads = null;
    final slow = provider.applyQuery(
      const PlantQuery(status: PlantStatusFilter.finished),
    );
    final fast = provider.applyQuery(
      const PlantQuery(status: PlantStatusFilter.active),
    );
    await Future.wait([slow, fast]);

    expect(provider.query.status, PlantStatusFilter.active);
    expect(provider.plants.every((p) => !p.isFinished), isTrue);
  });

  test('delete is optimistic and succeeds', () async {
    await provider.refresh();
    repo.gate = Completer<void>();

    final pending = provider.deletePlant(2);
    // Gone from the list before the server answers.
    expect(provider.plants.map((p) => p.id), [1, 3]);
    expect(provider.stats.total, 2);
    expect(provider.stats.needsAttention, 0);

    repo.gate!.complete();
    await pending;
    expect(repo.calls, ['delete:2']);
    expect(provider.plants.map((p) => p.id), [1, 3]);
  });

  test('a refused delete puts the plant back in its place', () async {
    await provider.refresh();
    repo.failNextWrite = const ApiException(
      statusCode: 409,
      message: 'Masih dipakai di jurnal.',
    );

    await expectLater(provider.deletePlant(2), throwsA(isA<ApiException>()));
    expect(provider.plants.map((p) => p.id), [1, 2, 3]);
    expect(provider.stats.total, 3);
  });

  test('bulk delete removes every selected plant in one call', () async {
    await provider.refresh();
    provider.toggleSelected(3);
    provider.toggleSelected(1);
    expect(provider.isSelecting, isTrue);

    await provider.deleteSelected();

    expect(repo.calls, ['bulk-delete:1,3']);
    expect(provider.plants.map((p) => p.id), [2]);
    expect(provider.isSelecting, isFalse);
  });

  test('a refused bulk delete restores all plants', () async {
    await provider.refresh();
    provider.selectAll();
    repo.failNextWrite = const ApiException(
      statusCode: 404,
      message: 'Tidak ditemukan.',
    );

    await expectLater(provider.deleteSelected(), throwsA(isA<ApiException>()));
    expect(provider.plants, hasLength(3));
  });

  test('selection toggles and clears', () async {
    await provider.refresh();
    provider.toggleSelected(1);
    provider.toggleSelected(1);
    expect(provider.selected, isEmpty);
    provider.selectAll();
    expect(provider.selected, {1, 2, 3});
    provider.clearSelection();
    expect(provider.isSelecting, isFalse);
  });

  test('upsert adds new plants on top and replaces edited ones', () async {
    await provider.refresh();
    provider.upsert(samplePlant(id: 9, name: 'Bayam'));
    provider.upsert(samplePlant(id: 1, name: 'Tomat ceri'));

    expect(provider.plants.map((p) => p.name), [
      'Bayam',
      'Tomat ceri',
      'Cabai',
      'Selada',
    ]);
  });

  test('a different user never sees the previous list', () async {
    provider.setOwner('farel');
    await provider.refresh();
    provider.toggleSelected(1);

    provider.setOwner('nadia');

    expect(provider.state, LoadState.idle);
    expect(provider.plants, isEmpty);
    expect(provider.selected, isEmpty);
    expect(provider.query, const PlantQuery());
  });

  test('a refused delete puts back only its own plant', () async {
    await provider.refresh();
    repo.gate = Completer<void>();
    repo.failNextWrite = const ApiException(message: 'Gagal.');
    final first = provider.deletePlant(1); // refused
    final second = provider.deletePlant(2); // succeeds
    expect(provider.plants.map((p) => p.name), ['Selada']);

    repo.gate!.complete();
    await expectLater(first, throwsA(isA<ApiException>()));
    await second;

    expect(provider.plants.map((p) => p.name), ['Tomat', 'Selada']);
    expect(provider.stats.total, 2);
  });

  test(
    'a delete that fails after another user logs in changes nothing',
    () async {
      await provider.refresh();
      repo.gate = Completer<void>();
      repo.failNextWrite = const ApiException(message: 'Gagal.');
      final pending = provider.deletePlant(1);

      provider.setOwner('pengguna-lain');
      repo.gate!.complete();
      await pending;

      expect(provider.plants, isEmpty);
      expect(provider.stats.total, 0);
    },
  );

  test(
    'with a filter active, an added plant is checked by the server',
    () async {
      await provider.applyQuery(
        const PlantQuery(status: PlantStatusFilter.finished),
      );
      final before = repo.queries.length;

      provider.upsert(samplePlant(id: 9, name: 'Bayam'));
      await Future<void>.delayed(Duration.zero);

      expect(repo.queries.length, before + 1);
      expect(provider.plants.map((p) => p.name), ['Selada']);
    },
  );
}
