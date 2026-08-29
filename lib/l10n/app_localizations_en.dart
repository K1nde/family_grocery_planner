// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Family Shopping Planner';

  @override
  String get welcomeTitle => 'Welcome!';

  @override
  String get welcomeSubtitle =>
      'Start planning family grocery shopping together today';

  @override
  String get emailTab => 'Email';

  @override
  String get phoneTab => 'Phone';

  @override
  String get emailLabel => 'Email';

  @override
  String get phoneLabel => 'Phone';

  @override
  String get emailHint => 'example@mail.com';

  @override
  String get phoneHint => '+1 (555) 123-4567';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'At least 8 characters';

  @override
  String get displayNameLabel => 'Display Name (optional)';

  @override
  String get displayNameHint => 'How others will see you';

  @override
  String get showPasswordTooltip => 'Show password';

  @override
  String get hidePasswordTooltip => 'Hide password';

  @override
  String get signInButton => 'Sign In';

  @override
  String get signUpButton => 'Create Account';

  @override
  String get noAccountPrompt => 'No account? ';

  @override
  String get alreadyHaveAccountPrompt => 'Already have an account? ';

  @override
  String get signUpLink => 'Sign Up';

  @override
  String get signInLink => 'Sign In';

  @override
  String get orDivider => 'OR WITH';

  @override
  String get signInWithGoogle => 'Sign in with Google';

  @override
  String get signInWithApple => 'Sign in with Apple';

  @override
  String get googleAuthLater => 'Sign in with Google will be available later';

  @override
  String get appleAuthLater => 'Sign in with Apple will be available later';

  @override
  String get termsFooter =>
      'BY SIGNING IN, YOU AGREE TO OUR TERMS OF SERVICE AND PRIVACY POLICY';

  @override
  String get invitedBanner =>
      'You\'ve been invited to join a family. Create an account or log in to continue.';

  @override
  String get enterValidEmail => 'Enter a valid email address';

  @override
  String get enterValidPhone => 'Enter a valid phone number';

  @override
  String passwordMinLength(int min) {
    return 'Password must be at least $min characters';
  }

  @override
  String get noInternetError => 'No internet connection. Try again.';

  @override
  String get joinFamily => 'Join Family';

  @override
  String get createFamily => 'Create Family';

  @override
  String get inviteCode => 'Invite Code';

  @override
  String get enterInviteCode => 'Enter invite code';

  @override
  String get inviteCodeHelper =>
      'Ask your family member for the 6-character invite code.';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get systemLanguage => 'System default';

  @override
  String get russian => 'Russian';

  @override
  String get english => 'English';

  @override
  String get verifyEmailTitle => 'Verify Email';

  @override
  String verifyEmailSubtitle(String email) {
    return 'We sent a 6-digit confirmation code to $email';
  }

  @override
  String get enterCodeLabel => 'Enter 6-digit code';

  @override
  String get verifyButton => 'Verify & Continue';

  @override
  String get resendCode => 'Resend code';

  @override
  String resendCodeIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String get changeEmail => 'Change email';

  @override
  String get invalidCodeError =>
      'Invalid verification code. Please check and try again.';

  @override
  String get codeExpiredError => 'Code has expired. Please request a new one.';

  @override
  String get tooManyAttemptsError =>
      'Too many failed attempts. Please request a new code.';

  @override
  String get codeSentSuccess => 'A new code has been sent to your email.';
}
