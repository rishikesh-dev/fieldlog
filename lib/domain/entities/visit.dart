enum VisitOutcome { completed, shopClosed, followUpNeeded }

/// A shop visit and its durable synchronization state.
class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.isSynced = false,
    this.attemptCount = 0,
    this.nextRetryAt,
  });

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;
  final bool isSynced;
  final int attemptCount;
  final DateTime? nextRetryAt;

  Visit markSynced() => Visit(
    id: id,
    shopName: shopName,
    outcome: outcome,
    note: note,
    createdAt: createdAt,
    isSynced: true,
    attemptCount: attemptCount,
  );

  Visit scheduleRetry(DateTime retryAt) => Visit(
    id: id,
    shopName: shopName,
    outcome: outcome,
    note: note,
    createdAt: createdAt,
    isSynced: false,
    attemptCount: attemptCount + 1,
    nextRetryAt: retryAt.toUtc(),
  );
}
