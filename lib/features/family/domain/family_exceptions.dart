// lib/features/family/domain/family_exceptions.dart

abstract class FamilyRepositoryException implements Exception {
  final String message;
  const FamilyRepositoryException([this.message = '']);
  
  @override
  String toString() => 'FamilyRepositoryException: $message';
}

class InvalidInviteCodeException extends FamilyRepositoryException {
  const InvalidInviteCodeException() : super('Invalid invite code format');
}

class FamilyNotFoundException extends FamilyRepositoryException {
  const FamilyNotFoundException() : super('Family not found');
}

class AlreadyMemberException extends FamilyRepositoryException {
  const AlreadyMemberException() : super('User is already a member');
}

class FamilyFullException extends FamilyRepositoryException {
  const FamilyFullException() : super('Family member limit reached');
}

class TooManyJoinAttemptsException extends FamilyRepositoryException {
  const TooManyJoinAttemptsException() : super('Too many join attempts');
}

class FamilyJoinFailedException extends FamilyRepositoryException {
  const FamilyJoinFailedException([super.message = 'Failed to join family']);
}