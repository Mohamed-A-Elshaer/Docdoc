import 'package:docdoc/features/bookAppoint/domain/repos/booking_notification_repo.dart';

class NotifyRescheduleSuccessUsecase {
  const NotifyRescheduleSuccessUsecase(this._bookingNotificationRepo);

  final BookingNotificationRepo _bookingNotificationRepo;

  Future<void> call({
    required String doctorName,
    required int notificationId,
    int? appointmentId,
    DateTime? appointmentStart,
  }) {
    return _bookingNotificationRepo.showRescheduleSuccess(
      doctorName: doctorName,
      notificationId: notificationId,
      appointmentId: appointmentId,
      appointmentStart: appointmentStart,
    );
  }
}
