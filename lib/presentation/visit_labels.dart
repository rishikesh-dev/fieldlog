import 'package:fieldlog/domain/entities/visit.dart';

extension VisitOutcomeLabel on VisitOutcome {
  String get label => switch (this) {
    VisitOutcome.completed => 'Completed',
    VisitOutcome.shopClosed => 'Shop closed',
    VisitOutcome.followUpNeeded => 'Follow-up needed',
  };
}
