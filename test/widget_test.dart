import 'package:fieldlog/application/log_visit.dart';
import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/presentation/screens/log_visit_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void _useTallViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 1600);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  testWidgets('validates and saves a trimmed visit', (tester) async {
    _useTallViewport(tester);
    LogVisitRequest? saved;
    await tester.pumpWidget(
      MaterialApp(home: LogVisitScreen(onSave: (visit) async => saved = visit)),
    );
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pump();
    expect(find.text('Enter a shop name'), findsOneWidget);
    expect(find.text('Select an outcome'), findsOneWidget);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, 3000),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('shopName')),
      '  Corner Market  ',
    );
    await tester.ensureVisible(find.text('Follow-up needed'));
    await tester.tap(find.text('Follow-up needed'));
    await tester.ensureVisible(find.byKey(const ValueKey('visitNote')));
    await tester.enterText(
      find.byKey(const ValueKey('visitNote')),
      '  Return Friday.  ',
    );
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(saved?.shopName, 'Corner Market');
    expect(saved?.outcome, VisitOutcome.followUpNeeded);
    expect(saved?.note, 'Return Friday.');
  });

  testWidgets('keeps the form open when local saving fails', (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: LogVisitScreen(
          onSave: (_) async => throw StateError('disk full'),
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('shopName')), 'Market');
    await tester.ensureVisible(find.text('Completed'));
    await tester.tap(find.text('Completed'));
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not save this visit on your device. Please try again.'),
      findsOneWidget,
    );
  });
}
