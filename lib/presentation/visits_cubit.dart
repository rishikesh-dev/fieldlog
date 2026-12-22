import 'dart:async';

import 'package:fieldlog/application/log_visit.dart';
import 'package:fieldlog/application/visit_sync_service.dart';
import 'package:fieldlog/domain/repositories/visit_repository.dart';
import 'package:fieldlog/presentation/visits_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Publishes visit snapshots and schedules retries while the app is running.
class VisitsCubit extends Cubit<VisitsState> {
  VisitsCubit({
    required this.repository,
    required this.logVisit,
    required this.syncService,
    required this.clock,
  }) : super(_snapshot(repository, clock()));

  final VisitRepository repository;
  final LogVisit logVisit;
  final VisitSyncService syncService;
  final DateTime Function() clock;
  Timer? _retryTimer;
  Timer? _dayTimer;
  bool _closing = false;

  static VisitsState _snapshot(
    VisitRepository repository,
    DateTime now, {
    bool isSyncing = false,
    String? syncError,
  }) {
    final date = now.toLocal();
    final visits = repository.getAllVisits();
    return VisitsState(
      today: visits.where((visit) {
        final created = visit.createdAt.toLocal();
        return created.year == date.year &&
            created.month == date.month &&
            created.day == date.day;
      }).toList(),
      date: date,
      pendingCount: visits.where((visit) => !visit.isSynced).length,
      isSyncing: isSyncing,
      syncError: syncError,
    );
  }

  void start() {
    if (_closing) return;
    _scheduleDayChange();
    unawaited(sync());
  }

  Future<void> save(LogVisitRequest request) async {
    await logVisit(request);
    if (_closing) return;
    _publish(isSyncing: state.isSyncing, syncError: state.syncError);
    unawaited(sync());
  }

  Future<void> sync({bool force = false}) async {
    if (state.isSyncing || _closing) return;
    _retryTimer?.cancel();
    _publish(isSyncing: true);
    String? error;
    try {
      await syncService.syncVisits(force: force);
    } catch (_) {
      error = 'Sync could not finish. It will retry automatically.';
    } finally {
      if (!_closing) {
        error = _scheduleRetry(error);
        _publish(isSyncing: false, syncError: error);
      }
    }
  }

  void _publish({required bool isSyncing, String? syncError}) {
    if (_closing) return;
    try {
      emit(
        _snapshot(
          repository,
          clock(),
          isSyncing: isSyncing,
          syncError: syncError,
        ),
      );
    } catch (_) {
      emit(
        VisitsState(
          today: state.today,
          date: state.date,
          pendingCount: state.pendingCount,
          isSyncing: isSyncing,
          syncError:
              'Could not read local visits. Sync will retry automatically.',
        ),
      );
    }
  }

  String? _scheduleRetry(String? error) {
    _retryTimer?.cancel();
    Duration delay = const Duration(seconds: 5);
    try {
      final pending = repository.getAllVisits().where((v) => !v.isSynced);
      if (pending.isEmpty && error == null) return null;
      if (error == null) {
        final now = clock().toUtc();
        Duration? earliest;
        for (final visit in pending) {
          final wait = visit.nextRetryAt?.difference(now) ?? Duration.zero;
          if (earliest == null || wait < earliest) earliest = wait;
        }
        if (earliest != null) delay = earliest;
      }
    } catch (_) {
      error = 'Sync could not read local storage. It will retry automatically.';
    }
    if (delay < const Duration(milliseconds: 100)) {
      delay = const Duration(milliseconds: 100);
    }
    _retryTimer = Timer(delay, () => unawaited(sync()));
    return error;
  }

  void _scheduleDayChange() {
    _dayTimer?.cancel();
    final now = clock().toLocal();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _dayTimer = Timer(tomorrow.difference(now), () {
      if (_closing) return;
      _publish(isSyncing: state.isSyncing, syncError: state.syncError);
      _scheduleDayChange();
    });
  }

  @override
  Future<void> close() {
    _closing = true;
    _retryTimer?.cancel();
    _dayTimer?.cancel();
    return super.close();
  }
}
