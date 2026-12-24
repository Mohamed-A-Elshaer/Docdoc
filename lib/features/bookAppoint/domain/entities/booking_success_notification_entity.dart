import 'appointment_reminder_notification_entity.dart' show notificationDoctorLabel;

class BookingSuccessNotificationEntity {
  const BookingSuccessNotificationEntity({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  factory BookingSuccessNotificationEntity.fromDoctorName(String doctorName) {
    final doctorLabel = notificationDoctorLabel(doctorName);
    return BookingSuccessNotificationEntity(
      title: 'Appointment is booked successfuly!',
      body:
          'You\'ve successfuly booked appointment with $doctorLabel',
    );
  }
}
