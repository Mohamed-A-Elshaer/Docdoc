import 'package:docdoc/core/helper_models/doctor_model.dart';

class UserAppointmentEntity {
  const UserAppointmentEntity({
    required this.supabaseRowId,
    required this.startTime,
    required this.endTime,
    required this.rawStatus,
    required this.doctor,
  });

  final int supabaseRowId;
  final DateTime startTime;
  final DateTime? endTime;
  final String rawStatus;
  final DoctorModel doctor;

  bool get isPending => rawStatus.toLowerCase().trim() == 'pending';

  bool hasEndedAt(DateTime now) =>
      isPending && endTime != null && !now.isBefore(endTime!);

  bool isOngoingAt(DateTime now) =>
      isPending &&
      endTime != null &&
      !now.isBefore(startTime) &&
      now.isBefore(endTime!);

  bool get isFinished {
    final s = rawStatus.toLowerCase().trim();
    return s == 'finished' || s == 'completed';
  }

  bool get isCancelled {
    final s = rawStatus.toLowerCase().trim();
    return s == 'cancelled' || s == 'canceled';
  }
}
