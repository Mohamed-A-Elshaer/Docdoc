import 'package:docdoc/core/services/database_service.dart';
import 'package:docdoc/core/services/supabase_auth_service.dart';
import 'package:docdoc/core/services/supabase_database_Service.dart';
import 'package:docdoc/features/auth/data/repos/auth_repo_imp.dart';
import 'package:docdoc/features/auth/domain/repos/auth_repo.dart';
import 'package:docdoc/features/bookAppoint/data/datasources/svg_asset_notification_image_datasource.dart';
import 'package:docdoc/features/bookAppoint/data/repos/booking_notification_repo_impl.dart';
import 'package:docdoc/features/bookAppoint/data/repos/booking_repo_imp.dart';
import 'package:docdoc/features/bookAppoint/domain/repos/booking_notification_repo.dart';
import 'package:docdoc/features/bookAppoint/domain/repos/booking_repo.dart';
import 'package:docdoc/features/bookAppoint/domain/usecases/notify_booking_success_usecase.dart';
import 'package:docdoc/features/bookAppoint/domain/usecases/notify_cancellation_success_usecase.dart';
import 'package:docdoc/features/bookAppoint/domain/usecases/notify_reschedule_success_usecase.dart';
import 'package:docdoc/features/my_appointments/data/appointments_refresh_notifier.dart';
import 'package:docdoc/features/notifications/data/repos/notifications_repo_impl.dart';
import 'package:docdoc/features/notifications/domain/repos/notifications_repo.dart';
import 'package:get_it/get_it.dart';

final getIt = GetIt.instance;

void setupGetit() {
  getIt.registerSingleton<SupabaseAuthService>(SupabaseAuthService());
  getIt.registerSingleton<DatabaseService>(SupabaseDatabaseService());
  getIt.registerSingleton<AuthRepo>(AuthRepoImp(
      supabaseAuthService: getIt<SupabaseAuthService>(),
      databaseService: getIt<DatabaseService>()));
  getIt.registerSingleton<BookingRepo>(
      BookingRepoImp(databaseService: getIt<DatabaseService>()));
  /*getIt.registerLazySingleton<SvgAssetNotificationImageDataSource>(
    SvgAssetNotificationImageDataSource.new,
  );*/
  getIt.registerLazySingleton<BookingNotificationRepo>(
    () => BookingNotificationRepoImpl(
      //imageDataSource: getIt<SvgAssetNotificationImageDataSource>(),
    ),
  );
  getIt.registerLazySingleton<NotifyBookingSuccessUsecase>(
    () => NotifyBookingSuccessUsecase(getIt<BookingNotificationRepo>()),
  );
  getIt.registerLazySingleton<NotifyCancellationSuccessUsecase>(
    () => NotifyCancellationSuccessUsecase(getIt<BookingNotificationRepo>()),
  );
  getIt.registerLazySingleton<NotifyRescheduleSuccessUsecase>(
    () => NotifyRescheduleSuccessUsecase(getIt<BookingNotificationRepo>()),
  );
  getIt.registerSingleton<AppointmentsRefreshNotifier>(
      AppointmentsRefreshNotifier());
  final notificationsRepo = NotificationsRepoImpl(
    databaseService: getIt<DatabaseService>(),
  );
  getIt.registerSingleton<NotificationsRepoImpl>(notificationsRepo);
  getIt.registerSingleton<NotificationsRepo>(notificationsRepo);
}
