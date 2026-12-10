import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/forgot_password_state.dart';
import 'auth_providers.dart';

final forgotPasswordControllerProvider =
    NotifierProvider<ForgotPasswordController, ForgotPasswordState>(
      ForgotPasswordController.new,
    );

class ForgotPasswordController extends Notifier<ForgotPasswordState> {
  @override
  ForgotPasswordState build() => const ForgotPasswordState();

  Future<void> submit(String email) async {
    if (state.isSubmitting) return;

    state = const ForgotPasswordState(status: ForgotPasswordStatus.submitting);
    try {
      await ref.read(authRepositoryProvider).forgotPassword(email: email);
      state = const ForgotPasswordState(
        status: ForgotPasswordStatus.success,
        message:
            'Jika email terdaftar, instruksi reset password telah dikirim. '
            'Periksa kotak masuk Anda.',
      );
    } on ApiException catch (error) {
      state = ForgotPasswordState(
        status: ForgotPasswordStatus.failure,
        message: error.message,
      );
    } catch (error) {
      state = ForgotPasswordState(
        status: ForgotPasswordStatus.failure,
        message: ErrorMapper.message(error),
      );
    }
  }

  void reset() {
    if (state.status == ForgotPasswordStatus.idle) return;
    state = const ForgotPasswordState();
  }
}
