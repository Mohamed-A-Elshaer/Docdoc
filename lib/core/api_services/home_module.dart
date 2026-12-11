import 'specialization_module.dart';
import 'package:docdoc/core/helper_functions/doctor_ratings_merger.dart';
import 'package:docdoc/core/helper_models/home_specialty_model.dart';

class HomeModule {
  Future<List<HomeSpecialtyModel>> getHomePage() async {
    final specialties = await SpecializationModule().getAllSpecializations();
    return specialties
        .map((specialty) => HomeSpecialtyModel(
              id: specialty.id,
              name: specialty.name,
              doctors: specialty.doctors,
            ))
        .toList();
  }

  Future<List<HomeSpecialtyModel>> getHomePageWithMergedRatings() async {
    final specialties = await getHomePage();
    return DoctorRatingsMerger.mergeIntoHome(specialties);
  }
}
