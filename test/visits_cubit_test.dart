import 'dart:async';

import 'package:fieldlog/application/log_visit.dart';
import 'package:fieldlog/application/ports/visit_endpoint.dart';
import 'package:fieldlog/application/visit_sync_service.dart';
import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/presentation/visits_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/visit_fixtures.dart';

class _BlockingEndpoint implements VisitEndpoint {
  final upload = Completer<void>();

  @override
  Future<void> uploadVisits(Visit visit) => upload.future;
}

void main() {
  test('publishes the saved visit and its synced state', () async {
    final repository = MemoryVisitRepository();
    final endpoint = _BlockingEndpoint();
    final now = DateTime(2026, 3, 8, 12);
    final cubit = VisitsCubit(
      repository: repository,
      logVisit: LogVisit(repository, newId: () => 'new', clock: () => now),
      syncService: VisitSyncService(
        visitEndpoint: endpoint,
        visitRepository: repository,
        clock: () => now,
      ),
      clock: () => now,
    );
    addTearDown(cubit.close);

    await cubit.save(
      const LogVisitRequest(
        shopName: '  Market  ',
        outcome: VisitOutcome.completed,
        note: '  Done  ',
      ),
    );
    expect(cubit.state.today.single.shopName, 'Market');
    expect(cubit.state.pendingCount, 1);
    expect(cubit.state.isSyncing, isTrue);
    expect(() => cubit.state.today.clear(), throwsUnsupportedError);

    final synced = cubit.stream.firstWhere((state) => !state.isSyncing);
    endpoint.upload.complete();
    final state = await synced;
    expect(state.today.single.isSynced, isTrue);
    expect(state.pendingCount, 0);
  });
}
