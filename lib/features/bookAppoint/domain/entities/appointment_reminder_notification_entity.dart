enum AppointmentReminderLead {
  oneDay(Duration(days: 1), '1 day'),
  fourHours(Duration(hours: 4), '4 hours'),
  thirtyMinutes(Duration(minutes: 30), '30 minutes');

  const AppointmentReminderLead(this.beforeAppointment, this.label);

  final Duration beforeAppointment;
  final String label;

  bool get persistInApp => this == AppointmentReminderLead.thirtyMinutes;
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
    return AppointmentReminderNotificationEntity(
      title: "Don't forget your appointment with Dr. $doctorName",
      body:
          "You've a booked an appointment with Dr. $doctorName that will be after ${lead.label}, be ready!",
    );
  }
}

class AppointmentReminderNotificationIds {
  static const _base = 700000000;

  static int forLead({
    required int appointmentId,
    required AppointmentReminderLead lead,
  }) {
    final bounded = appointmentId.abs() % 50000000;
    return _base + bounded * 3 + lead.index;
  }

  static List<int> allFor(int appointmentId) {
    return AppointmentReminderLead.values
        .map(
          (lead) => forLead(appointmentId: appointmentId, lead: lead),
        )
        .toList();
  }
}
