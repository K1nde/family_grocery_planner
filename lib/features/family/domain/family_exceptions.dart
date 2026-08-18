class FamilyNotFoundException implements Exception {
  final String message;
  const FamilyNotFoundException([
    this.message = 'Family not found',
  ]);
  @override
  String toString() => 'FamilyNotFoundException: $message';
}

class InvalidInviteCodeException implements Exception {
  final String message;
  const InvalidInviteCodeException([
    this.message = 'Invite code must be exactly 6 characters',
  ]);
  @override
  String toString() => 'InvalidInviteCodeException: $message';
}

class AlreadyMemberException implements Exception {
  final String message;
  const AlreadyMemberException([
    this.message = 'User is already a member of this family',
  ]);
  @override
  String toString() => 'AlreadyMemberException: $message';
}

class FamilyRepositoryException implements Exception {
  final String message;
  final Object? cause;
  const FamilyRepositoryException(this.message, [this.cause]);
  @override
  String toString() => 'FamilyRepositoryException: $message';
}