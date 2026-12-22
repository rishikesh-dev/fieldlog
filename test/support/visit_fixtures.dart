import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/domain/repositories/visit_repository.dart';

class MemoryVisitRepository implements VisitRepository {
  final Map<String, Visit> visits = {};

  @override
  List<Visit> getAllVisits() =>
      visits.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<void> saveVisit(Visit visit) async {
    visits[visit.id] = visit;
  }
}

Visit makeVisit({
  String id = 'visit-1',
  DateTime? createdAt,
  String shopName = 'Corner Market',
}) => Visit(
  id: id,
  shopName: shopName,
  outcome: VisitOutcome.completed,
  note: 'Spoke with the owner.',
  createdAt: (createdAt ?? DateTime(2026, 3, 8, 12)).toUtc(),
);
