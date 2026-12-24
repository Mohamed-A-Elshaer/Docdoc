enum AppNotificationKind { booked, cancelled, rescheduled, reminder }

extension AppNotificationKindX on AppNotificationKind {
  String get typeValue {
    switch (this) {
      case AppNotificationKind.booked:
        return 'appointment_success';
      case AppNotificationKind.cancelled:
        return 'appointment_cancelled';
      case AppNotificationKind.rescheduled:
        return 'schedule_changed';
      case AppNotificationKind.reminder:
        return 'appointment_reminder';
    }
  }

  static AppNotificationKind fromType(String? type) {
    switch (type) {
      case 'appointment_cancelled':
        return AppNotificationKind.cancelled;
      case 'schedule_changed':
        return AppNotificationKind.rescheduled;
      case 'appointment_reminder':
        return AppNotificationKind.reminder;
      case 'appointment_success':
      default:
        return AppNotificationKind.booked;
    }
  }
}

class AppNotificationEntity {
  const AppNotificationEntity({
    required this.id,
    required this.kind,
    required this.doctorName,
    required this.createdAt,
    required this.isRead,
    required this.appointmentId,
    this.reminderLeadMinutes = 30,
  });

  final String id;
  final AppNotificationKind kind;
  final String doctorName;
  final DateTime createdAt;
  final bool isRead;
  final int appointmentId;
  final int reminderLeadMinutes;

  String get _doctorLabel {
    final name = doctorName.trim();
    if (name.isEmpty) return 'your doctor';
    return name.toLowerCase().startsWith('dr.') ? name : 'Dr. $name';
  }

  String get listTitle {
    switch (kind) {
      case AppNotificationKind.booked:
        return 'Appointment Success';
      case AppNotificationKind.cancelled:
        return 'Appointment Cancelled';
      case AppNotificationKind.rescheduled:
        return 'Schedule Changed';
      case AppNotificationKind.reminder:
        return "Don't forget your appointment with $_doctorLabel";
    }
  }

  String get listDescription {
    switch (kind) {
      case AppNotificationKind.booked:
        return "Congratulations - your appointment with $_doctorLabel is confirmed! We're looking forward to meeting with you and helping you achieve your goals.";
      case AppNotificationKind.cancelled:
        return 'You have successfully canceled your appointment with $_doctorLabel. 50% of the funds will be returned to your account.';
      case AppNotificationKind.rescheduled:
        return 'You have successfully changed your appointment with $_doctorLabel. Don’t forget to active your reminder.';
      case AppNotificationKind.reminder:
        final lead = reminderLeadMinutes == 240 ? '4 hours' : '30 minutes';
        return "You've a booked an appointment with $_doctorLabel that will be after $lead, be ready!";
    }
  }

  factory AppNotificationEntity.fromSupabaseRow(
    Map<String, dynamic> json, {
    required String doctorName,
  }) {
    final rawAppointmentId = json['appointment_id'];
    final appointmentId = rawAppointmentId is int
        ? rawAppointmentId
        : int.tryParse(rawAppointmentId?.toString() ?? '') ?? 0;

    return AppNotificationEntity(
      id: json['id']?.toString() ??
          '${appointmentId}_${json['created_at'] ?? ''}',
      kind: AppNotificationKindX.fromType(json['type']?.toString()),
      doctorName: doctorName,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
      isRead: json['is_read'] == true,
      appointmentId: appointmentId,
      reminderLeadMinutes:
          int.tryParse(json['reminder_lead_minutes']?.toString() ?? '') ?? 30,
    );
  }
}
