import 'dart:async';

import 'package:fieldlog/application/log_visit.dart';
import 'package:fieldlog/application/visit_sync_service.dart';
import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/domain/repositories/visit_repository.dart';
import 'package:flutter/foundation.dart';

/// Drives the screens and schedules retries while the app is running.
class VisitsController extends ChangeNotifier {
  VisitsController({
    required this.repository,
    required this.logVisit,
    required this.syncService,
    required this.clock,
  });

  final VisitRepository repository;
  final LogVisit logVisit;
  final VisitSyncService syncService;
  final DateTime Function() clock;
  Timer? _retryTimer;
  Timer? _dayTimer;
  bool _running = false;
  bool _disposed = false;
  String? _syncError;

  bool get isSyncing => _running;
  String? get syncError => _syncError;
  int get pendingCount =>
      repository.getAllVisits().where((v) => !v.isSynced).length;

  List<Visit> get today {
    final now = clock().toLocal();
    return repository.getAllVisits().where((visit) {
      final date = visit.createdAt.toLocal();
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).toList();
  }

  void start() {
    _scheduleDayChange();
    unawaited(sync());
  }

  Future<void> save(LogVisitRequest request) async {
    await logVisit(request);
    _notify();
    unawaited(sync());
  }

  Future<void> sync({bool force = false}) async {
    if (_running || _disposed) return;
    _retryTimer?.cancel();
    _running = true;
    _syncError = null;
    _notify();
    try {
      await syncService.syncVisits(force: force);
    } catch (_) {
      _syncError = 'Sync could not finish. It will retry automatically.';
    } finally {
      _running = false;
      if (!_disposed) {
        _scheduleRetry();
        _notify();
      }
    }
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    Duration delay = const Duration(seconds: 5);
    try {
      final pending = repository.getAllVisits().where((v) => !v.isSynced);
      if (pending.isEmpty && _syncError == null) return;
      if (_syncError == null) {
        final now = clock().toUtc();
        Duration? earliest;
        for (final visit in pending) {
          final wait = visit.nextRetryAt?.difference(now) ?? Duration.zero;
          if (earliest == null || wait < earliest) earliest = wait;
        }
        if (earliest != null) delay = earliest;
      }
    } catch (_) {
      _syncError =
          'Sync could not read local storage. It will retry automatically.';
    }
    if (delay < const Duration(milliseconds: 100)) {
      delay = const Duration(milliseconds: 100);
    }
    _retryTimer = Timer(delay, () => unawaited(sync()));
  }

  void _scheduleDayChange() {
    _dayTimer?.cancel();
    final now = clock().toLocal();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _dayTimer = Timer(tomorrow.difference(now), () {
      _notify();
      _scheduleDayChange();
    });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    _dayTimer?.cancel();
    super.dispose();
  }
}
