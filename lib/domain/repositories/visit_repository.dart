import 'package:fieldlog/domain/entities/visit.dart';

/// Local persistence port. Saving an existing ID updates that visit.
abstract interface class VisitRepository {
  Future<void> saveVisit(Visit visit);
  List<Visit> getAllVisits();
}
