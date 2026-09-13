import 'package:docdoc/features/bookAppoint/domain/repos/booking_notification_repo.dart';

class NotifyBookingSuccessUsecase {
  const NotifyBookingSuccessUsecase(this._bookingNotificationRepo);

  final BookingNotificationRepo _bookingNotificationRepo;

  Future<void> call({
    required String doctorName,
    required int notificationId,
  }) {
    return _bookingNotificationRepo.showBookingSuccess(
      doctorName: doctorName,
      notificationId: notificationId,
    );
  }
}
