/// Lifecycle of a submitted form, shared by the form BLoCs.
enum FormStatus {
  initial,
  submitting,
  success,
  failure;

  bool get isSubmitting => this == FormStatus.submitting;

  bool get isSuccess => this == FormStatus.success;

  bool get isFailure => this == FormStatus.failure;
}
