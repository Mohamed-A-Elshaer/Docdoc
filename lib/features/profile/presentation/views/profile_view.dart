import 'package:docdoc/features/profile/presentation/views/widgets/profile_view_body.dart';
import 'package:flutter/material.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key, this.onMyAppointmentsTap});

  final VoidCallback? onMyAppointmentsTap;

  static const routeName = 'profile';

  @override
  Widget build(BuildContext context) {
    return ProfileViewBody(onMyAppointmentsTap: onMyAppointmentsTap);
  }
}
