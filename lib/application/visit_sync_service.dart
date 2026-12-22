import 'dart:math' as math;

import 'package:fieldlog/application/ports/visit_endpoint.dart';
import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/domain/repositories/visit_repository.dart';

/// Sends due visits and records the result locally. A failed upload remains
/// pending across restarts. Repository failures propagate to the caller.
class VisitSyncService {
  VisitSyncService({
    required this.visitEndpoint,
    required this.visitRepository,
    required this.clock,
  });

  final VisitEndpoint visitEndpoint;
  final VisitRepository visitRepository;
  final DateTime Function() clock;
  Future<void>? _inFlight;

  Future<void> syncVisits({bool force = false}) {
    final active = _inFlight;
    if (active != null) return active;
    late final Future<void> flight;
    flight = _sync(force).whenComplete(() => _inFlight = null);
    _inFlight = flight;
    return flight;
  }

  Future<void> _sync(bool force) async {
    final pending = visitRepository.getAllVisits().where((v) => !v.isSynced);
    for (final visit in pending) {
      final now = clock().toUtc();
      if (!force &&
          visit.nextRetryAt != null &&
          visit.nextRetryAt!.isAfter(now)) {
        continue;
      }

      Visit updated;
      try {
        await visitEndpoint.uploadVisits(visit);
        updated = visit.markSynced();
      } on Exception {
        final seconds = math.min(
          300,
          2 * (1 << math.min(visit.attemptCount, 8)),
        );
        updated = visit.scheduleRetry(
          clock().toUtc().add(Duration(seconds: seconds)),
        );
      }
      await visitRepository.saveVisit(updated);
    }
  }
}
