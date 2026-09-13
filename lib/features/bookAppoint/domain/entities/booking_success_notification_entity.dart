class BookingSuccessNotificationEntity {
  const BookingSuccessNotificationEntity({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  factory BookingSuccessNotificationEntity.fromDoctorName(String doctorName) {
    return BookingSuccessNotificationEntity(
      title: 'Appointment is booked successfuly!',
      body:
          'You\'ve successfuly booked appointment with Dr. $doctorName',
    );
  }
}
