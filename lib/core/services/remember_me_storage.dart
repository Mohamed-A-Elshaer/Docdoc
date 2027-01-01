import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase may refresh tokens, but only an explicit login starts the 14 days.
class RememberMeStorage extends SharedPreferencesLocalStorage {
  RememberMeStorage(
      {required super.persistSessionKey, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  static const maximumAge = Duration(days: 14);
  final DateTime Function() _clock;
  String? _userId;
  DateTime? _startedAt;

  DateTime? get deadline => _startedAt?.add(maximumAge);

  bool permits(String? uid, {DateTime? reminderAt}) {
    final start = _startedAt;
    if (uid == null || uid != _userId || start == null) return false;
    final now = _clock().toUtc();
    final end = start.add(maximumAge);
    return !now.isBefore(start) &&
        now.isBefore(end) &&
        (reminderAt == null ||
            (reminderAt.isAfter(now) && reminderAt.isBefore(end)));
  }

  @override
  Future<void> initialize() async {
    await super.initialize();
    final saved = await super.accessToken();
    if (saved == null) return;
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      _startedAt = DateTime.tryParse(data['rememberedAt'] as String)?.toUtc();
      _userId = data['user']['id'] as String;
      if (permits(_userId)) return;
    } catch (_) {
      // Old sessions have no explicit opt-in.
    }
    await removePersistedSession();
  }

  @override
  Future<bool> hasAccessToken() async =>
      permits(_userId) && await super.hasAccessToken();

  @override
  Future<String?> accessToken() async {
    if (!permits(_userId)) return null;
    return super.accessToken();
  }

  Future<void> remember(Session session) async {
    _userId = session.user.id;
    _startedAt = _clock().toUtc();
    await persistSession(jsonEncode(session.toJson()));
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    final data = jsonDecode(persistSessionString) as Map<String, dynamic>;
    if (!permits(data['user']['id'] as String?)) return;
    data['rememberedAt'] = _startedAt!.toIso8601String();
    await super.persistSession(jsonEncode(data));
  }

  @override
  Future<void> removePersistedSession() {
    _userId = null;
    _startedAt = null;
    return super.removePersistedSession();
  }
}
