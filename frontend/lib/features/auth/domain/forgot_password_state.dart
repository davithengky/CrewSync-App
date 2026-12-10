enum ForgotPasswordStatus { idle, submitting, success, failure }

class ForgotPasswordState {
  const ForgotPasswordState({
    this.status = ForgotPasswordStatus.idle,
    this.message,
  });

  final ForgotPasswordStatus status;
  final String? message;

  bool get isSubmitting => status == ForgotPasswordStatus.submitting;
  bool get isSuccess => status == ForgotPasswordStatus.success;
  bool get hasError => status == ForgotPasswordStatus.failure;
}
