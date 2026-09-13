abstract class BookingNotificationRepo {
  Future<void> showBookingSuccess({
    required String doctorName,
    required int notificationId,
  });
}
