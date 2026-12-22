import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/domain/repositories/visit_repository.dart';

class LogVisitRequest {
  const LogVisitRequest({
    required this.shopName,
    required this.outcome,
    required this.note,
  });

  final String shopName;
  final VisitOutcome outcome;
  final String note;
}

/// Saves locally before any network work is attempted.
class LogVisit {
  const LogVisit(this.repository, {required this.newId, required this.clock});

  final VisitRepository repository;
  final String Function() newId;
  final DateTime Function() clock;

  Future<void> call(LogVisitRequest request) async {
    final shopName = request.shopName.trim();
    if (shopName.isEmpty) throw ArgumentError('Shop name is required');
    await repository.saveVisit(
      Visit(
        id: newId(),
        shopName: shopName,
        outcome: request.outcome,
        note: request.note.trim(),
        createdAt: clock().toUtc(),
      ),
    );
  }
}
