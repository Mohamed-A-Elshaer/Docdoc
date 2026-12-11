import 'package:supabase_flutter/supabase_flutter.dart';

import '../helper_functions/doctor_ratings_merger.dart';
import '../helper_models/doctor_model.dart';
import '../helper_models/specialization_model.dart';
import 'doctor_module.dart';

class SpecializationModule {
  static const _catalogColumns =
      'id, name, doctors(${DoctorModule.catalogColumns})';

  Future<List<DoctorModel>> getDoctorsBySpecializationName(String name) async {
    final row = await Supabase.instance.client
        .from('specializations')
        .select(_catalogColumns)
        .eq('name', name)
        .order('id', referencedTable: 'doctors')
        .maybeSingle();
    if (row == null) return [];
    return DoctorRatingsMerger.mergeIntoDoctors(
      SpecializationModel.fromJson(row).doctors,
    );
  }

  Future<List<SpecializationModel>> getAllSpecializations() async {
    final rows = await Supabase.instance.client
        .from('specializations')
        .select(_catalogColumns)
        .order('id')
        .order('id', referencedTable: 'doctors');
    return rows.map(SpecializationModel.fromJson).toList();
  }

  Future<List<SpecializationModel>> showDoctorsSpecializations({
    required int categoryId,
  }) async {
    final rows = await Supabase.instance.client
        .from('specializations')
        .select(_catalogColumns)
        .eq('id', categoryId)
        .order('id', referencedTable: 'doctors');
    return rows.map(SpecializationModel.fromJson).toList();
  }
}
