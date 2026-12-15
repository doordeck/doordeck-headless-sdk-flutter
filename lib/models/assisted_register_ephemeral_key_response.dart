class AssistedRegisterEphemeralKeyResponse {
  /// The key was not registered yet: call `verify` with the code sent to the user.
  final bool requiresVerification;

  /// The server refused to send another verification code for now: try again later.
  final bool requiresRetry;

  AssistedRegisterEphemeralKeyResponse({
    required this.requiresVerification,
    this.requiresRetry = false,
  });

  factory AssistedRegisterEphemeralKeyResponse.fromMap(Map<String, dynamic> map) {
    return AssistedRegisterEphemeralKeyResponse(
      requiresVerification: map['requiresVerification'],
      requiresRetry: map['requiresRetry'] ?? false,
    );
  }
}
