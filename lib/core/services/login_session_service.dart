import 'dart:async';
import 'dart:developer';

import 'package:docdoc/core/services/local_notifications_service.dart';
import 'package:docdoc/core/services/remember_me_storage.dart';
import 'package:docdoc/features/auth/presentation/views/sign_in_view.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoginSessionService with WidgetsBindingObserver {
  LoginSessionService._();
  static final instance = LoginSessionService._();

  late final RememberMeStorage storage;
  late final GlobalKey<NavigatorState> _navigator;
  Timer? _timer;
  String? _activeUser;
  int _generation = 0;
  GoTrueClient get _auth => Supabase.instance.client.auth;

  bool get remembered => storage.permits(_auth.currentSession?.user.id);

  // A new login is a different session even for the same account.
  int? get activeSession {
    if (_activeUser == null || _activeUser != _auth.currentSession?.user.id) {
      return null;
    }
    if (storage.deadline != null && !remembered) return null;
    return _generation;
  }

  Future<void> scheduleReminder({
    required int session,
    required int id,
    required DateTime fireAt,
    required String title,
    required String body,
  }) async {
    if (session != activeSession) return;
    if (storage.deadline != null &&
        !storage.permits(_activeUser, reminderAt: fireAt)) {
      return;
    }
    await LocalNotificationsService.scheduleLocalNotification(
      id: id,
      title: title,
      body: body,
      scheduledAt: fireAt,
    );
    if (session != activeSession) {
      await LocalNotificationsService.cancelLocalNotification(id);
    }
  }

  Future<void> initialize(
      RememberMeStorage store, GlobalKey<NavigatorState> navigator) async {
    storage = store;
    _navigator = navigator;
    WidgetsBinding.instance.addObserver(this);
    _auth.onAuthStateChange.listen((state) {
      if (_activeUser != null && state.session?.user.id != _activeUser) {
        unawaited(_clear());
        _showLogin();
      }
    }, onError: (Object error) => _checkDeadline());
    if (remembered) {
      _activeUser = _auth.currentUser!.id;
      _checkDeadline();
    } else {
      await _clear();
    }
  }

  Future<void> start({required bool rememberMe}) async {
    final uid = _auth.currentUser?.id;
    await _clear();
    final session = _auth.currentSession;
    if (session == null || session.user.id != uid) return;
    _activeUser = session.user.id;
    if (rememberMe) {
      await storage.remember(session);
      _checkDeadline();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkDeadline();
  }

  void _checkDeadline() {
    _timer?.cancel();
    final deadline = storage.deadline;
    if (deadline == null) return;
    if (!remembered) {
      unawaited(logout());
      return;
    }
    _timer = Timer(deadline.difference(DateTime.now().toUtc()), _checkDeadline);
  }

  Future<void> _clear() async {
    _generation++;
    _activeUser = null;
    _timer?.cancel();
    LocalNotificationsService.pendingAppointmentNavigation.value = false;
    await Future.wait([
      storage.removePersistedSession(),
      LocalNotificationsService.cancelAppointmentReminders(),
    ]);
  }

  void _showLogin() {
    _navigator.currentState
        ?.pushNamedAndRemoveUntil(SignInView.routeName, (_) => false);
  }

  Future<void> logout() async {
    final cleanup = _clear();
    final signOut = _auth.signOut(scope: SignOutScope.local);
    _showLogin();
    try {
      await Future.wait([cleanup, signOut]);
    } catch (_) {
      log('Could not complete session cleanup', name: 'LoginSessionService');
    }
  }
}
