import 'package:fieldlog/application/log_visit.dart';
import 'package:fieldlog/application/ports/visit_endpoint.dart';
import 'package:fieldlog/application/visit_sync_service.dart';
import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/presentation/screens/today_screen.dart';
import 'package:fieldlog/presentation/visits_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/visit_fixtures.dart';

class _AcceptEndpoint implements VisitEndpoint {
  @override
  Future<void> uploadVisits(Visit visit) async {}
}

void main() {
  testWidgets('today shows local visits and their sync status', (tester) async {
    final now = DateTime(2026, 3, 8, 12);
    final repository = MemoryVisitRepository();
    await repository.saveVisit(makeVisit(id: 'pending', createdAt: now));
    await repository.saveVisit(
      makeVisit(
        id: 'synced',
        shopName: 'Main Street',
        createdAt: now,
      ).markSynced(),
    );
    await repository.saveVisit(
      makeVisit(
        id: 'old',
        shopName: 'Yesterday',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    );
    final cubit = VisitsCubit(
      repository: repository,
      logVisit: LogVisit(repository, newId: () => 'new', clock: () => now),
      syncService: VisitSyncService(
        visitEndpoint: _AcceptEndpoint(),
        visitRepository: repository,
        clock: () => now,
      ),
      clock: () => now,
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider<VisitsCubit>.value(
        value: cubit,
        child: const MaterialApp(home: TodayScreen()),
      ),
    );
    expect(find.text('Today’s visits'), findsOneWidget);
    expect(find.text('Sunday, March 8'), findsOneWidget);
    expect(find.text('Corner Market'), findsOneWidget);
    expect(find.text('Main Street'), findsOneWidget);
    expect(find.text('Yesterday'), findsNothing);
    expect(find.text('Waiting to sync'), findsOneWidget);
    expect(find.text('Synced'), findsOneWidget);

    await tester.tap(find.text('Log a visit'));
    await tester.pumpAndSettle();
    expect(find.text('Visit details'), findsOneWidget);
  });
}
