import 'package:fieldlog/domain/entities/visit.dart';

/// An immutable snapshot for the visit screens.
class VisitsState {
  VisitsState({
    required List<Visit> today,
    required this.date,
    required this.pendingCount,
    this.isSyncing = false,
    this.syncError,
  }) : today = List.unmodifiable(today);

  final List<Visit> today;
  final DateTime date;
  final int pendingCount;
  final bool isSyncing;
  final String? syncError;
}
