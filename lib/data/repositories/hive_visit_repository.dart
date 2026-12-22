import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/domain/repositories/visit_repository.dart';
import 'package:hive/hive.dart';

/// Maps the on-device Hive schema to domain visits. Existing records remain
/// readable when optional retry fields are absent.
class HiveVisitRepository implements VisitRepository {
  HiveVisitRepository(this.box);

  final Box<Map> box;

  static Future<HiveVisitRepository> open() async =>
      HiveVisitRepository(await Hive.openBox<Map>('visits'));

  Future<void> close() => box.close();

  @override
  Future<void> saveVisit(Visit visit) => box.put(visit.id, {
    'id': visit.id,
    'shopName': visit.shopName,
    'outcome': visit.outcome.name,
    'note': visit.note,
    'createdAt': visit.createdAt.toUtc().toIso8601String(),
    'isSynced': visit.isSynced,
    'attemptCount': visit.attemptCount,
    'nextRetryAt': visit.nextRetryAt?.toUtc().toIso8601String(),
  });

  @override
  List<Visit> getAllVisits() =>
      box.values.map(_decode).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Visit _decode(Map<dynamic, dynamic> map) => Visit(
    id: map['id'] as String,
    shopName: map['shopName'] as String,
    outcome: VisitOutcome.values.byName(map['outcome'] as String),
    note: map['note'] as String,
    createdAt: DateTime.parse(map['createdAt'] as String).toUtc(),
    isSynced: map['isSynced'] as bool,
    attemptCount: map['attemptCount'] as int? ?? 0,
    nextRetryAt: map['nextRetryAt'] == null
        ? null
        : DateTime.parse(map['nextRetryAt'] as String).toUtc(),
  );
}
