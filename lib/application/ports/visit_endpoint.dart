import 'package:fieldlog/domain/entities/visit.dart';

/// Uploads a visit. Implementations should use its ID as an idempotency key.
abstract interface class VisitEndpoint {
  Future<void> uploadVisits(Visit visit);
}
