import 'package:intl/intl.dart';

DateTime? parseAppointmentStartTime(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  if (s.isEmpty) return null;
  try {
    final parsed = DateTime.parse(s);
    return parsed.isUtc ? parsed.toLocal() : parsed;
  } catch (_) {}
  try {
    return DateFormat('EEEE, MMMM d, yyyy h:mm a').parse(s);
  } catch (_) {}
  try {
    return DateFormat('yyyy-MM-dd HH:mm').parse(s);
  } catch (_) {}
  return null;
}
