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
    return RescheduleSuccessNotificationEntity(
      title: 'Appointmet has been rescheduled successfully',
      body:
          'Appointment with Dr. $doctorName has been rescheduled successfully',
    );
  }
}
