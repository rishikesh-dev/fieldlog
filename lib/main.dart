import 'dart:async';

import 'package:fieldlog/application/log_visit.dart';
import 'package:fieldlog/application/visit_sync_service.dart';
import 'package:fieldlog/data/local_visit_endpoint.dart';
import 'package:fieldlog/data/repositories/hive_visit_repository.dart';
import 'package:fieldlog/presentation/screens/today_screen.dart';

import 'package:fieldlog/presentation/visits_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final repository = await HiveVisitRepository.open();
  final clock = DateTime.now;
  final endpoint = LocalVisitEndpoint(
    failFirstAttempt: const bool.fromEnvironment('FIELDLOG_FAIL_FIRST'),
  );
  final cubit = VisitsCubit(
    repository: repository,
    logVisit: LogVisit(repository, newId: const Uuid().v4, clock: clock),
    syncService: VisitSyncService(
      visitEndpoint: endpoint,
      visitRepository: repository,
      clock: clock,
    ),
    clock: clock,
  );
  runApp(FieldlogApp(cubit: cubit));
}

class FieldlogApp extends StatefulWidget {
  const FieldlogApp({super.key, required this.cubit});

  final VisitsCubit cubit;

  @override
  State<FieldlogApp> createState() => _FieldlogAppState();
}

class _FieldlogAppState extends State<FieldlogApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.cubit.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.cubit.sync();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(widget.cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xff163c39);
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xff167c70),
      brightness: Brightness.light,
    ).copyWith(primary: const Color(0xff126b60), surface: Colors.white);
    return BlocProvider<VisitsCubit>.value(
      value: widget.cubit,
      child: MaterialApp(
        title: 'Fieldlog',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: scheme,
          scaffoldBackgroundColor: const Color(0xfff6f7f2),
          textTheme: ThemeData.light().textTheme.apply(
            bodyColor: ink,
            displayColor: ink,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xffd7e1d9)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xffd7e1d9)),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        home: const TodayScreen(),
      ),
    );
  }
}
