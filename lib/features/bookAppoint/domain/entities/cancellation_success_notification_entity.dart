import 'appointment_reminder_notification_entity.dart' show notificationDoctorLabel;

class CancellationSuccessNotificationEntity {
  const CancellationSuccessNotificationEntity({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  factory CancellationSuccessNotificationEntity.fromDoctorName(
    String doctorName,
  ) {
    final doctorLabel = notificationDoctorLabel(doctorName);
    return CancellationSuccessNotificationEntity(
      title: 'Appointment has been cancelled successfully',
      body:
          'Appointment with $doctorLabel has been cancelled succesfully',
    );
  }
}
