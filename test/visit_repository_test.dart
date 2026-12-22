import 'dart:io';

import 'package:fieldlog/data/repositories/hive_visit_repository.dart';
import 'package:fieldlog/domain/entities/visit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'support/visit_fixtures.dart';

void main() {
  late Directory directory;
  late HiveVisitRepository repository;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('fieldlog_hive_');
    Hive.init(directory.path);
    repository = await HiveVisitRepository.open();
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('visits and retry state survive closing and reopening Hive', () async {
    final visit = makeVisit().scheduleRetry(DateTime.utc(2026, 3, 8, 14));
    await repository.saveVisit(visit);
    await repository.close();

    repository = await HiveVisitRepository.open();
    final restored = repository.getAllVisits().single;
    expect(restored.id, visit.id);
    expect(restored.shopName, visit.shopName);
    expect(restored.outcome, VisitOutcome.completed);
    expect(restored.note, visit.note);
    expect(restored.createdAt, visit.createdAt);
    expect(restored.isSynced, isFalse);
    expect(restored.attemptCount, 1);
    expect(restored.nextRetryAt, visit.nextRetryAt);

    await repository.saveVisit(restored.markSynced());
    expect(repository.getAllVisits(), hasLength(1));
    expect(repository.getAllVisits().single.isSynced, isTrue);
    expect(repository.getAllVisits().single.nextRetryAt, isNull);
  });

  test('reads older records without retry fields', () async {
    await repository.box.put('old', {
      'id': 'old',
      'shopName': 'Old Shop',
      'outcome': 'shopClosed',
      'note': '',
      'createdAt': '2026-03-08T12:00:00.000Z',
      'isSynced': false,
    });
    final visit = repository.getAllVisits().single;
    expect(visit.outcome, VisitOutcome.shopClosed);
    expect(visit.attemptCount, 0);
    expect(visit.nextRetryAt, isNull);
  });
}
