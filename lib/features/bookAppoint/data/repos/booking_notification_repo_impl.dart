import 'package:docdoc/core/services/local_notifications_service.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/booking_success_notification_entity.dart';
import 'package:docdoc/features/bookAppoint/domain/repos/booking_notification_repo.dart';

class BookingNotificationRepoImpl implements BookingNotificationRepo {
  /*BookingNotificationRepoImpl({
    required SvgAssetNotificationImageDataSource imageDataSource,
  }) : _imageDataSource = imageDataSource;

  final SvgAssetNotificationImageDataSource _imageDataSource;*/

  @override
  Future<void> showBookingSuccess({
    required String doctorName,
    required int notificationId,
  }) async {
    final notification =
        BookingSuccessNotificationEntity.fromDoctorName(doctorName);
   /* final imageBytes = await _imageDataSource.toPngBytes(
      assetPath: Assets.imagesBookingConfirmed,
    );*/

    await LocalNotificationsService.showLocalNotification(
      id: notificationId,
      title: notification.title,
      body: notification.body,
      //imageBytes: imageBytes,
    );
  }
}
