String notificationDoctorLabel(String doctorName) {
  final name = doctorName.trim();
  return name.toLowerCase().startsWith('dr.') ? name : 'Dr. $name';
}

enum AppointmentReminderLead {
  fourHours(Duration(hours: 4), '4 hours', 1),
  thirtyMinutes(Duration(minutes: 30), '30 minutes', 2);

  const AppointmentReminderLead(
      this.beforeAppointment, this.label, this.notificationOffset);

  final Duration beforeAppointment;
  final String label;
  final int notificationOffset;

  static AppointmentReminderLead? forSavedReminder({
    required int minutes,
    required DateTime fireAt,
    required DateTime? appointmentStart,
    required String? status,
    required DateTime now,
  }) {
    if (status != 'pending' ||
        appointmentStart == null ||
        !fireAt.isAfter(now)) {
      return null;
    }
    for (final lead in values) {
      if (lead.beforeAppointment.inMinutes == minutes &&
          appointmentStart
              .subtract(lead.beforeAppointment)
              .isAtSameMomentAs(fireAt)) {
        return lead;
      }
    }
    return null;
  }
}

class AppointmentReminderNotificationEntity {
  const AppointmentReminderNotificationEntity({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  factory AppointmentReminderNotificationEntity.fromDoctorName({
    required String doctorName,
    required AppointmentReminderLead lead,
  }) {
    final doctorLabel = notificationDoctorLabel(doctorName);
    return AppointmentReminderNotificationEntity(
      title: "Don't forget your appointment with $doctorLabel",
      body:
          "You've a booked an appointment with $doctorLabel that will be after ${lead.label}, be ready!",
    );
  }
}

class AppointmentReminderNotificationIds {
  static const _base = 700000000;
  static const _appointmentCount = 50000000;

  static bool isReminder(int id) =>
      id >= _base && id < _base + _appointmentCount * 3;

  static int forLead({
    required int appointmentId,
    required AppointmentReminderLead lead,
  }) {
    final bounded = appointmentId.abs() % _appointmentCount;
    return _base + bounded * 3 + lead.notificationOffset;
  }

  static List<int> allFor(int appointmentId) {
    final base = _base + (appointmentId.abs() % _appointmentCount) * 3;
    // Include the former one-day reminder ID so it can still be cancelled.
    return [base, base + 1, base + 2];
  }
}
