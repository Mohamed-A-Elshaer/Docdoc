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
    return CancellationSuccessNotificationEntity(
      title: 'Appointment has been cancelled successfully',
      body:
          'Appointment with Dr. $doctorName has been cancelled succesfully',
    );
  }
}
