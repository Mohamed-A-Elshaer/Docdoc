import 'package:docdoc/core/api_services/doctor_module.dart';
import 'package:docdoc/core/helper_functions/parse_appointment_start_time.dart';
import 'package:docdoc/core/helper_models/doctor_model.dart';
import 'package:docdoc/core/services/get_it_service.dart';
import 'package:docdoc/features/bookAppoint/domain/repos/booking_repo.dart';
import 'package:docdoc/features/my_appointments/domain/entities/user_appointment_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MyAppointmentsLoader {
  Future<List<UserAppointmentEntity>> loadForCurrentUser() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return [];

    final rows = await getIt<BookingRepo>().getAppointmentsForUser(user.id);
    if (rows.isEmpty) return [];
    final doctors = await DoctorModule().getAllDoctorsWithMergedRatings();
    final byDoctorId = <int, DoctorModel>{
      for (final d in doctors) d.id: d,
    };

    final result = <UserAppointmentEntity>[];
    for (final row in rows) {
      final rawId = row['id'];
      final rowId =
          rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      if (rowId == null) continue;

      final rawDoc = row['doctors_id'];
      final docId =
          rawDoc is int ? rawDoc : int.tryParse(rawDoc?.toString() ?? '');
      if (docId == null) continue;

      final doctor = byDoctorId[docId];
      if (doctor == null) continue;

      final start = parseAppointmentStartTime(row['start_time']);
      if (start == null) continue;

      final status = row['status']?.toString() ?? '';

      result.add(
        UserAppointmentEntity(
          supabaseRowId: rowId,
          startTime: start,
          endTime: parseAppointmentStartTime(row['end_time']),
          rawStatus: status,
          doctor: doctor,
        ),
      );
    }

    result.sort((a, b) => b.startTime.compareTo(a.startTime));
    return result;
  }
}
