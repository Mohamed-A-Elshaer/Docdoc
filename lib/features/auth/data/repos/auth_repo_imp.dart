import 'dart:developer';
import 'package:dartz/dartz.dart';
import 'package:docdoc/core/errors/exceptions.dart';
import 'package:docdoc/core/errors/failures.dart';
import 'package:docdoc/core/utils/backend_endpoint.dart';
import 'package:docdoc/core/services/database_service.dart';
import 'package:docdoc/core/services/supabase_auth_service.dart';
import 'package:docdoc/features/auth/data/models/user_model.dart';
import 'package:docdoc/features/auth/domain/entities/user_entity.dart';
import 'package:docdoc/features/auth/domain/repos/auth_repo.dart';
import 'package:docdoc/features/auth/presentation/views/fill_your_profile_view.dart';
import 'package:flutter/cupertino.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepoImp extends AuthRepo {
  final SupabaseAuthService supabaseAuthService;
  final DatabaseService databaseService;
  AuthRepoImp(
      {required this.supabaseAuthService, required this.databaseService});
  @override
  Future<Either<Failures, UserEntity>> signUpUser(
      String email, String password) async {
    User? user;
    try {
      user = await supabaseAuthService.signUpUser(
          email: email, password: password);
      var userEntity = UserModel.fromSupabaseUser(user);

      // Create / upsert base user data
      await addUserDataToDatabase(user: userEntity);

      // Explicitly set is_profile_completed = false in Supabase users table
      try {
        await Supabase.instance.client
            .from(BackendEndpoint.addUserData)
            .update({'is_profile_completed': false}).eq('uid', user.id);
      } catch (e) {
        log('Warning: Failed to set is_profile_completed=false on sign up: $e');
      }

      return right(userEntity);
    } on CustomException catch (e) {
      if (user != null) {
        await supabaseAuthService.deleteUser(userId: user.id);
      }
      return left(ServerFailures(e.message));
    } catch (e) {
      if (user != null) {
        await supabaseAuthService.deleteUser(userId: user.id);
      }
      log('Exception in AuthRepoImp.signUpUser: ${e.toString()}');
      return left(ServerFailures('An error occured. Please try again later.'));
    }
  }

  @override
  Future<Either<Failures, UserEntity>> signInUser(
      String email, String password, BuildContext context) async {
    try {
      final user = await supabaseAuthService.signInUser(
          email: email, password: password);

      final userData = await databaseService.getUserData(
        path: BackendEndpoint.addUserData,
        uid: user.id,
      );

      if (userData != null) {
        // Check if profile is completed or not.
        // Treat only explicit true as completed; null/false => not completed.
        final bool isProfileCompleted =
            userData['is_profile_completed'] == true;
        if (!isProfileCompleted) {
          if (!context.mounted) {
            return right(UserModel.fromMap(userData));
          }

          Navigator.pushReplacementNamed(
            context,
            FillYourProfileView.routeName,
            arguments: UserModel.fromMap(userData),
          );

          // Stop executing the rest of the method
          return right(UserModel.fromMap(userData));
        }

        return right(UserModel.fromMap(userData));
      }

      return right(UserModel.fromSupabaseUser(user));
    } on CustomException catch (e) {
      return left(ServerFailures(e.message));
    } catch (e) {
      log('Exception in AuthRepoImp.signInUser: ${e.toString()}');
      return left(ServerFailures('An error occured. Please try again later.'));
    }
  }

  @override
  Future<Either<Failures, UserEntity>> signInWithGoogle() async {
    try {
      var user = await supabaseAuthService.signInWithGoogle();
      final userData = await databaseService.getUserData(
        path: BackendEndpoint.addUserData,
        uid: user.id,
      );

      if (userData != null) {
        return right(UserModel.fromMap(userData));
      }

      // First time OAuth user - create user data similar to signUpUser
      var userEntity = UserModel.fromSupabaseUser(user);
      await addUserDataToDatabase(user: userEntity);

      // Explicitly set is_profile_completed = false
      try {
        await Supabase.instance.client
            .from(BackendEndpoint.addUserData)
            .update({'is_profile_completed': false}).eq('uid', user.id);
      } catch (e) {
        log('Warning: Failed to set is_profile_completed=false for OAuth user: $e');
      }

      return right(userEntity);
    } on CustomException catch (e) {
      return left(ServerFailures(e.message));
    } catch (e) {
      log('Exception in AuthRepoImp.signInWithGoogle: ${e.toString()}');
      return left(ServerFailures('An error occured. Please try again later.'));
    }
  }

  @override
  Future<Either<Failures, UserEntity>> signInWithFacebook() async {
    try {
      var user = await supabaseAuthService.signInWithFacebook();
      final userData = await databaseService.getUserData(
        path: BackendEndpoint.addUserData,
        uid: user.id,
      );

      if (userData != null) {
        return right(UserModel.fromMap(userData));
      }

      // First time OAuth user - create user data similar to signUpUser
      var userEntity = UserModel.fromSupabaseUser(user);
      await addUserDataToDatabase(user: userEntity);

      // Explicitly set is_profile_completed = false
      try {
        await Supabase.instance.client
            .from(BackendEndpoint.addUserData)
            .update({'is_profile_completed': false}).eq('uid', user.id);
      } catch (e) {
        log('Warning: Failed to set is_profile_completed=false for OAuth user: $e');
      }

      return right(userEntity);
    } on CustomException catch (e) {
      return left(ServerFailures(e.message));
    } catch (e) {
      log('Exception in AuthRepoImp.signInWithFacebook: ${e.toString()}');
      return left(ServerFailures('An error occured. Please try again later.'));
    }
  }

  @override
  Future addUserDataToDatabase({required UserEntity user}) async {
    await databaseService.addUserDataToDatabase(
        path: BackendEndpoint.addUserData, data: user.toMap());
  }

  @override
  Future<Either<Failures, UserEntity>> submitProfile(
      {required UserEntity user}) async {
    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null || currentUser.id != user.uid) {
        return left(ServerFailures('User not authenticated'));
      }

      await databaseService.addUserDataToDatabase(
        path: BackendEndpoint.addUserData,
        data: {...user.toMap(), 'is_profile_completed': true},
      );
      return right(user);
    } on CustomException catch (e) {
      return left(ServerFailures(e.message));
    } catch (e) {
      log('Exception in AuthRepoImp.submitProfile: ${e.toString()}');
      return left(ServerFailures('An error occured. Please try again later.'));
    }
  }
}
