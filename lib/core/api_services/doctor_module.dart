import 'package:docdoc/core/helper_functions/doctor_ratings_merger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../helper_models/doctor_model.dart';

class DoctorModule {
  static const catalogColumns = '''
    id, name, email, phone, photo, gender, address, description, degree,
    appoint_price, start_time, end_time,
    specialization:specializations(id, name),
    city:cities(id, name, governrate:governorates(id, name))
  ''';

  Future<List<DoctorModel>> getAllDoctors() async {
    final rows = await Supabase.instance.client
        .from('doctors')
        .select(catalogColumns)
        .order('id');
    return rows.map(DoctorModel.fromJson).toList();
  }

  /// Same as [getAllDoctors] but replaces rating/count with Supabase aggregates when present.
  Future<List<DoctorModel>> getAllDoctorsWithMergedRatings() async {
    final doctors = await getAllDoctors();
    return DoctorRatingsMerger.mergeIntoDoctors(doctors);
  }
}
