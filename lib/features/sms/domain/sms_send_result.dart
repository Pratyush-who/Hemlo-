class SmsSendResult {
  const SmsSendResult._({
    required this.isSuccess,
    this.errorMessage,
  });

  const SmsSendResult.success() : this._(isSuccess: true);

  const SmsSendResult.failure(String message)
      : this._(isSuccess: false, errorMessage: message);

  final bool isSuccess;
  final String? errorMessage;
}
