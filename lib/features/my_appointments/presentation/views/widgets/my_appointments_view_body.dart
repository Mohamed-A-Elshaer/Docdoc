import 'dart:async';

import 'package:docdoc/core/widgets/custom_app_bar.dart';
import 'package:docdoc/core/widgets/synced_tab_bar_page_view.dart';
import 'package:docdoc/features/bookAppoint/domain/repos/booking_repo.dart';
import 'package:docdoc/features/bookAppoint/domain/usecases/notify_cancellation_success_usecase.dart';
import 'package:docdoc/core/services/get_it_service.dart';
import 'package:docdoc/core/services/database_service.dart';
import 'package:docdoc/core/utils/backend_endpoint.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:docdoc/features/my_appointments/data/appointments_refresh_notifier.dart';
import 'package:docdoc/features/my_appointments/data/my_appointments_loader.dart';
import 'package:docdoc/features/my_appointments/domain/entities/user_appointment_entity.dart';
import 'package:docdoc/features/my_appointments/presentation/views/reschedule_appointment_view.dart';
import 'package:docdoc/features/my_appointments/presentation/views/widgets/my_appointment_cards.dart';
import 'package:flutter/cupertino.dart'
    show CupertinoAlertDialog, CupertinoDialogAction, showCupertinoDialog;
import 'package:flutter/material.dart';

class MyAppointmentsViewBody extends StatefulWidget {
  const MyAppointmentsViewBody({super.key, this.showBackButton = true});
  final bool showBackButton;

  @override
  State<MyAppointmentsViewBody> createState() => _MyAppointmentsViewBodyState();
}

class _MyAppointmentsViewBodyState extends State<MyAppointmentsViewBody> {
  final MyAppointmentsLoader _loader = MyAppointmentsLoader();
  final AppointmentsRefreshNotifier _refreshNotifier =
      getIt<AppointmentsRefreshNotifier>();
  List<UserAppointmentEntity> _all = [];
  bool _loading = true;
  String? _error;
  DateTime _now = DateTime.now();
  Timer? _boundaryTimer;
  late final AppLifecycleListener _lifecycleListener;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () => _updateClock(syncPast: true),
    );
    _refreshNotifier.addListener(_onAppointmentsChanged);
    _load();
  }

  @override
  void dispose() {
    _boundaryTimer?.cancel();
    _lifecycleListener.dispose();
    _refreshNotifier.removeListener(_onAppointmentsChanged);
    super.dispose();
  }

  void _onAppointmentsChanged() {
    if (!mounted) return;
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _loader.loadForCurrentUser();
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _all = list;
        _loading = false;
      });
      _updateClock(syncPast: true);
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _updateClock({bool syncPast = false}) {
    _boundaryTimer?.cancel();
    final previous = _now;
    final now = DateTime.now();
    setState(() => _now = now);
    DateTime? next;
    for (final item in _all) {
      if (!item.isPending || item.hasEndedAt(now)) continue;
      final boundary =
          item.startTime.isAfter(now) ? item.startTime : item.endTime;
      if (boundary != null && (next == null || boundary.isBefore(next))) {
        next = boundary;
      }
    }
    if (next != null) {
      _boundaryTimer = Timer(next.difference(now), _updateClock);
    }
    if (_all.any((item) =>
        item.hasEndedAt(now) && (syncPast || !item.hasEndedAt(previous)))) {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid != null) {
        unawaited(getIt<DatabaseService>()
            .markPastPendingAppointmentsAsFinishedForUser(
          path: BackendEndpoint.addAppointmentData,
          userUid: uid,
        )
            .catchError((Object error) {
          debugPrint('Failed to sync completed appointments: $error');
        }));
      }
    }
  }

  List<UserAppointmentEntity> _byPending() {
    final items =
        _all.where((e) => e.isPending && !e.hasEndedAt(_now)).toList();
    items.sort((a, b) => a.startTime.compareTo(b.startTime));
    return items;
  }

  List<UserAppointmentEntity> _byFinished() =>
      _all.where((e) => e.isFinished || e.hasEndedAt(_now)).toList();

  List<UserAppointmentEntity> _byCancelled() =>
      _all.where((e) => e.isCancelled).toList();

  Future<void> _cancel(UserAppointmentEntity item) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Alert'),
        content: const Text('Do you really want to cancel the appointment?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep', style: TextStyle(color: Colors.black)),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        !DateTime.now().isBefore(item.startTime)) {
      return;
    }

    await getIt<BookingRepo>().updateAppointmentById(
      id: item.supabaseRowId,
      data: {'status': 'cancelled'},
    );
    unawaited(
      getIt<NotifyCancellationSuccessUsecase>().call(
        doctorName: item.doctor.name,
        notificationId: item.supabaseRowId,
        appointmentId: item.supabaseRowId,
      ),
    );
  }

  Future<void> _openReschedule(UserAppointmentEntity item) async {
    await Navigator.pushNamed<bool>(
      context,
      RescheduleAppointmentView.routeName,
      arguments: RescheduleAppointmentArgs(
        doctor: item.doctor,
        initialStartTime: item.startTime,
        supabaseAppointmentId: item.supabaseRowId,
      ),
    );
  }

  Widget _buildListForTab(List<UserAppointmentEntity> items, int tabIndex) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text(_error!, textAlign: TextAlign.center));
    }
    if (items.isEmpty) {
      return Center(
        child: Text(
          tabIndex == 0
              ? 'No upcoming appointments'
              : tabIndex == 1
                  ? 'No completed appointments'
                  : 'No cancelled appointments',
          style: const TextStyle(color: Color(0xff757575)),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          if (tabIndex == 0) {
            return MyAppointmentUpcomingCard(
              item: item,
              isOngoing: item.isOngoingAt(_now),
              onCancel: () => _cancel(item),
              onReschedule: () => _openReschedule(item),
            );
          }
          final kind = tabIndex == 1
              ? MyAppointmentHistoryKind.completed
              : MyAppointmentHistoryKind.cancelled;
          return MyAppointmentHistoryCard(item: item, kind: kind);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'My Appointments',
        leftPadding: widget.showBackButton ? 0 : 100,
        showLeading: widget.showBackButton,
        onTap: widget.showBackButton ? () => Navigator.of(context).pop() : null,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: SyncedTabBarPageView(
          tabLabels: const ['Upcoming', 'Completed', 'Cancelled'],
          pageBuilder: (context, index) {
            final items = index == 0
                ? _byPending()
                : index == 1
                    ? _byFinished()
                    : _byCancelled();
            return _buildListForTab(items, index);
          },
        ),
      ),
    );
  }
}
