import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/presentation/visit_labels.dart';
import 'package:fieldlog/presentation/screens/log_visit_screen.dart';
import 'package:fieldlog/presentation/visits_cubit.dart';
import 'package:fieldlog/presentation/visits_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

const _ink = Color(0xff163c39);
const _muted = Color(0xff536b64);
const _teal = Color(0xff126b60);

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  void _openForm(BuildContext context) {
    final cubit = context.read<VisitsCubit>();
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => LogVisitScreen(onSave: cubit.save)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VisitsCubit, VisitsState>(
      builder: (context, state) {
        final visits = state.today;
        final pending = state.pendingCount;
        final cubit = context.read<VisitsCubit>();
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  children: [
                    const _BrandBar(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FIELD ACTIVITY',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: _teal,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.6,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Today’s visits',
                              style: Theme.of(context).textTheme.headlineLarge
                                  ?.copyWith(
                                    color: _ink,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.6,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatDate(state.date),
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 24),
                            _Overview(
                              count: visits.length,
                              pending: pending,
                              syncing: state.isSyncing,
                              onSync: () => cubit.sync(force: true),
                            ),
                            if (state.syncError != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                state.syncError!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                            const SizedBox(height: 28),
                            Row(
                              children: [
                                const Text(
                                  'Visit log',
                                  style: TextStyle(
                                    color: _ink,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${visits.length} today',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (visits.isEmpty)
                              const _EmptyLog()
                            else
                              for (final visit in visits) ...[
                                _VisitCard(visit: visit),
                                const SizedBox(height: 12),
                              ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _openForm(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Log a visit'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

String _formatDate(DateTime date) {
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${days[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
}

class _BrandBar extends StatelessWidget {
  const _BrandBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _teal,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.route_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 11),
          const Text(
            'Fieldlog',
            style: TextStyle(
              color: _ink,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.count,
    required this.pending,
    required this.syncing,
    required this.onSync,
  });

  final int count;
  final int pending;
  final bool syncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xff28544d),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.fact_check_outlined,
              color: Color(0xffb6e5cb),
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count ${count == 1 ? 'visit' : 'visits'} logged',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  syncing
                      ? 'Syncing visits…'
                      : pending == 0
                      ? 'All visits are synced'
                      : '$pending waiting to sync',
                  style: const TextStyle(
                    color: Color(0xffb9d5c9),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          if (pending > 0)
            IconButton(
              tooltip: 'Sync pending visits now',
              onPressed: syncing ? null : onSync,
              icon: Icon(
                Icons.sync_rounded,
                color: syncing ? const Color(0xff89a69b) : Colors.white,
              ),
            )
          else
            const Icon(Icons.cloud_done_outlined, color: Color(0xffb6e5cb)),
        ],
      ),
    );
  }
}

class _EmptyLog extends StatelessWidget {
  const _EmptyLog();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xffdfe6dc)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xffe6f2e9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront_outlined,
              color: _teal,
              size: 31,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No visits yet',
            style: TextStyle(
              color: _ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Log your first shop visit to start today’s record.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 15, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(visit.createdAt.toLocal())
        .format(context);
    final statusColor = visit.isSynced ? _teal : const Color(0xff805315);
    final statusBackground = visit.isSynced
        ? const Color(0xffe5f3eb)
        : const Color(0xffffefd5);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xffdfe6dc)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            visit.shopName,
            style: const TextStyle(
              color: _ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${visit.outcome.label} · $time',
            style: const TextStyle(color: _muted, fontSize: 14),
          ),
          if (visit.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              visit.note,
              style: const TextStyle(color: _ink, fontSize: 15, height: 1.4),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusBackground,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  visit.isSynced
                      ? Icons.cloud_done_outlined
                      : Icons.schedule_rounded,
                  size: 15,
                  color: statusColor,
                ),
                const SizedBox(width: 5),
                Text(
                  visit.isSynced
                      ? 'Synced'
                      : visit.attemptCount > 0
                      ? 'Retry scheduled'
                      : 'Waiting to sync',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
