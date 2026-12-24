import 'package:docdoc/constants.dart';
import 'package:docdoc/core/utils/assets.dart';
import 'package:docdoc/core/services/shared_preferences_singelton.dart';
import 'package:docdoc/core/services/local_notifications_service.dart';
import 'package:docdoc/features/home/presentation/views/home_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:docdoc/features/on_boarding/presentation/views/on_boarding_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../auth/presentation/views/sign_in_view.dart';

class SplashViewBody extends StatefulWidget {
  const SplashViewBody({super.key});

  @override
  State<SplashViewBody> createState() => _SplashViewBodyState();
}

class _SplashViewBodyState extends State<SplashViewBody> {
  @override
  void initState() {
    executeNavigation();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      body: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            SvgPicture.asset(
              Assets.imagesAppEmblem,
              width: screenWidth,
              fit: BoxFit.fitWidth,
            ),
            SvgPicture.asset(Assets.imagesAppLogo),
          ],
        ),
      ),
    );
  }

  void executeNavigation() {
    Future.delayed(const Duration(seconds: 3), () async {
      if (!mounted) return;
      if (LocalNotificationsService.pendingAppointmentNavigation.value) {
        final client = Supabase.instance.client;
        final user = client.auth.currentUser;
        if (user != null && client.auth.currentSession != null) {
          try {
            final profile = await client
                .from('users')
                .select('is_profile_completed')
                .eq('uid', user.id)
                .maybeSingle();
            if (!mounted) return;
            if (profile?['is_profile_completed'] == true &&
                client.auth.currentUser?.id == user.id) {
              Navigator.pushReplacementNamed(context, HomeView.routeName);
              return;
            }
          } catch (_) {
            // Continue through the regular sign-in flow if the session cannot be verified.
          }
        }
      }
      if (!mounted) return;
      bool isOnBoardingViewSeen = Prefs.getBool(kIsOnBoardingViewSeen);
      if (isOnBoardingViewSeen) {
        Navigator.pushReplacementNamed(context, SignInView.routeName);
      } else {
        Navigator.pushReplacementNamed(context, OnBoardingView.routeName);
      }
    });
  }
}
