import 'package:docdoc/features/auth/presentation/views/fill_your_profile_view.dart';
import 'package:docdoc/features/auth/presentation/views/widgets/sign_in_view_body.dart';
import 'package:docdoc/features/home/presentation/views/home_view.dart';
import 'package:docdoc/core/services/get_it_service.dart';
import 'package:docdoc/core/services/login_session_service.dart';
import 'package:docdoc/core/services/database_service.dart';
import 'package:docdoc/core/utils/backend_endpoint.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../core/helper_functions/build_error_bar.dart';
import '../../cubits/signin_cubits/signin_cubit.dart';

class SignInViewBodyBlocConsumer extends StatelessWidget {
  const SignInViewBodyBlocConsumer({
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    return Builder(builder: (context) {
      return BlocConsumer<SigninCubit, SigninState>(
        builder: (BuildContext context, state) {
          return const SignInViewBody();
        },
        listener: (BuildContext context, Object? state) async {
          if (state is SigninSuccess) {
            final userUid = Supabase.instance.client.auth.currentUser?.id;
            if (userUid == null || userUid.isEmpty) return;
            getIt<DatabaseService>()
                .markPastPendingAppointmentsAsFinishedForUser(
              path: BackendEndpoint.addAppointmentData,
              userUid: userUid,
            );
            final signedInUser = state.userEntity;
            final missingProfileData =
                signedInUser.isProfileCompleted != true ||
                    signedInUser.name == null ||
                    signedInUser.phone == null ||
                    signedInUser.birthdate == null ||
                    signedInUser.gender == null;
            if (missingProfileData) {
              Navigator.pushReplacementNamed(
                context,
                FillYourProfileView.routeName,
                arguments: signedInUser,
              );
              return;
            }
            await LoginSessionService.instance.start(
              rememberMe: context.read<SigninCubit>().rememberMe,
            );
            if (!context.mounted ||
                Supabase.instance.client.auth.currentUser?.id != userUid) {
              return;
            }
            Navigator.pushNamedAndRemoveUntil(
                context, HomeView.routeName, (_) => false);
          }
          if (state is SigninFailure) {
            buildErrorBar(context, state.message);
          }
        },
      );
    });
  }
}
