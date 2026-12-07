abstract class BookingNotificationRepo {
  Future<void> showBookingSuccess({
    required String doctorName,
    required int notificationId,
    int? appointmentId,
    DateTime? appointmentStart,
  });

  Future<void> showCancellationSuccess({
    required String doctorName,
    required int notificationId,
    int? appointmentId,
  });

  Future<void> showRescheduleSuccess({
    required String doctorName,
    required int notificationId,
    int? appointmentId,
    DateTime? appointmentStart,
  });
}
