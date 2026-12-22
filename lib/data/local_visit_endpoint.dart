import 'package:fieldlog/application/ports/visit_endpoint.dart';
import 'package:fieldlog/domain/entities/visit.dart';

/// A local stand-in for a remote server. No visit leaves the device.
/// Received records last only for this endpoint instance's lifetime.
class LocalVisitEndpoint implements VisitEndpoint {
  LocalVisitEndpoint({this.shouldFail = false, this.failFirstAttempt = false});

  bool shouldFail;
  final bool failFirstAttempt;
  final Map<String, Visit> _received = {};

  List<Visit> get receivedVisits => List.unmodifiable(_received.values);

  @override
  Future<void> uploadVisits(Visit visit) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (_received.containsKey(visit.id)) return;
    if (shouldFail || (failFirstAttempt && visit.attemptCount == 0)) {
      throw Exception('Simulated connection failure');
    }
    _received[visit.id] = visit;
  }
}
