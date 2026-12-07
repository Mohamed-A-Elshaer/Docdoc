import 'package:docdoc/features/bookAppoint/domain/repos/booking_notification_repo.dart';

class NotifyCancellationSuccessUsecase {
  const NotifyCancellationSuccessUsecase(this._bookingNotificationRepo);

  final BookingNotificationRepo _bookingNotificationRepo;

  Future<void> call({
    required String doctorName,
    required int notificationId,
    int? appointmentId,
  }) {
    return _bookingNotificationRepo.showCancellationSuccess(
      doctorName: doctorName,
      notificationId: notificationId,
      appointmentId: appointmentId,
    );
  }
}
