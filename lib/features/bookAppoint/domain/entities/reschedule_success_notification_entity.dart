import 'appointment_reminder_notification_entity.dart' show notificationDoctorLabel;

class RescheduleSuccessNotificationEntity {
  const RescheduleSuccessNotificationEntity({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  factory RescheduleSuccessNotificationEntity.fromDoctorName(
    String doctorName,
  ) {
    final doctorLabel = notificationDoctorLabel(doctorName);
    return RescheduleSuccessNotificationEntity(
      title: 'Appointmet has been rescheduled successfully',
      body:
          'Appointment with $doctorLabel has been rescheduled successfully',
    );
  }
}
