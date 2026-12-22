import 'dart:async';

import 'package:fieldlog/application/ports/visit_endpoint.dart';
import 'package:fieldlog/application/visit_sync_service.dart';
import 'package:fieldlog/data/local_visit_endpoint.dart';
import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/presentation/visits_cubit.dart';
import 'package:fieldlog/application/log_visit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/visit_fixtures.dart';

class _FailOnceEndpoint implements VisitEndpoint {
  int calls = 0;

  @override
  Future<void> uploadVisits(Visit visit) async {
    calls++;
    if (calls == 1) throw Exception('offline');
  }
}

class _BlockingEndpoint implements VisitEndpoint {
  final completer = Completer<void>();
  int calls = 0;

  @override
  Future<void> uploadVisits(Visit visit) {
    calls++;
    return completer.future;
  }
}

void main() {
  late MemoryVisitRepository repository;
  late DateTime now;
  late _FailOnceEndpoint endpoint;
  late VisitSyncService service;

  setUp(() {
    repository = MemoryVisitRepository();
    now = DateTime.utc(2026, 3, 8, 12);
    endpoint = _FailOnceEndpoint();
    service = VisitSyncService(
      visitEndpoint: endpoint,
      visitRepository: repository,
      clock: () => now,
    );
  });

  test('failed uploads wait for backoff, then sync the same visit', () async {
    await repository.saveVisit(makeVisit());
    await service.syncVisits();
    final pending = repository.getAllVisits().single;
    expect(pending.isSynced, isFalse);
    expect(pending.attemptCount, 1);
    expect(pending.nextRetryAt, now.add(const Duration(seconds: 2)));

    await service.syncVisits();
    expect(endpoint.calls, 1);
    now = now.add(const Duration(seconds: 2));
    await service.syncVisits();
    final synced = repository.getAllVisits().single;
    expect(endpoint.calls, 2);
    expect(synced.id, pending.id);
    expect(synced.isSynced, isTrue);
    expect(synced.nextRetryAt, isNull);
  });

  test('manual sync bypasses the scheduled retry', () async {
    await repository.saveVisit(makeVisit());
    await service.syncVisits();
    await service.syncVisits(force: true);
    expect(endpoint.calls, 2);
    expect(repository.getAllVisits().single.isSynced, isTrue);
  });

  test('concurrent sync requests share one upload', () async {
    final blocking = _BlockingEndpoint();
    final sync = VisitSyncService(
      visitEndpoint: blocking,
      visitRepository: repository,
      clock: () => now,
    );
    await repository.saveVisit(makeVisit());
    final first = sync.syncVisits();
    final second = sync.syncVisits(force: true);
    expect(identical(first, second), isTrue);
    expect(blocking.calls, 1);
    blocking.completer.complete();
    await Future.wait([first, second]);
    expect(repository.getAllVisits().single.isSynced, isTrue);
  });

  test('cubit automatically retries a failed upload', () async {
    final cubit = VisitsCubit(
      repository: repository,
      logVisit: LogVisit(repository, newId: () => 'id', clock: DateTime.now),
      syncService: VisitSyncService(
        visitEndpoint: endpoint,
        visitRepository: repository,
        clock: DateTime.now,
      ),
      clock: DateTime.now,
    );
    addTearDown(cubit.close);
    await repository.saveVisit(makeVisit());
    await cubit.sync();
    expect(repository.getAllVisits().single.isSynced, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 2400));
    expect(repository.getAllVisits().single.isSynced, isTrue);
    expect(endpoint.calls, 2);
  });

  test('local endpoint can simulate a first-attempt failure', () async {
    final local = LocalVisitEndpoint(failFirstAttempt: true);
    await expectLater(local.uploadVisits(makeVisit()), throwsException);
    final visit = makeVisit().scheduleRetry(now);
    await local.uploadVisits(visit);
    await local.uploadVisits(visit);
    expect(local.receivedVisits.single.id, visit.id);
    expect(LocalVisitEndpoint().receivedVisits, isEmpty);
  });
}
