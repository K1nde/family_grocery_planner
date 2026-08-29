import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Shopping Planner'**
  String get appTitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome!'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start planning grocery shopping together today'**
  String get welcomeSubtitle;

  /// No description provided for @emailTab.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailTab;

  /// No description provided for @phoneTab.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneTab;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneLabel;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'example@mail.com'**
  String get emailHint;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'+1 (555) 123-4567'**
  String get phoneHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordHint;

  /// No description provided for @displayNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display Name (optional)'**
  String get displayNameLabel;

  /// No description provided for @displayNameHint.
  ///
  /// In en, this message translates to:
  /// **'How others will see you'**
  String get displayNameHint;

  /// No description provided for @showPasswordTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPasswordTooltip;

  /// No description provided for @hidePasswordTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePasswordTooltip;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInButton;

  /// No description provided for @signUpButton.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get signUpButton;

  /// No description provided for @noAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'No account? '**
  String get noAccountPrompt;

  /// No description provided for @alreadyHaveAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? '**
  String get alreadyHaveAccountPrompt;

  /// No description provided for @signUpLink.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUpLink;

  /// No description provided for @signInLink.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInLink;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'OR WITH'**
  String get orDivider;

  /// No description provided for @signInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get signInWithGoogle;

  /// No description provided for @signInWithApple.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple'**
  String get signInWithApple;

  /// No description provided for @googleAuthLater.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google will be available later'**
  String get googleAuthLater;

  /// No description provided for @appleAuthLater.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple will be available later'**
  String get appleAuthLater;

  /// No description provided for @termsFooter.
  ///
  /// In en, this message translates to:
  /// **'BY SIGNING IN, YOU AGREE TO OUR TERMS OF SERVICE AND PRIVACY POLICY'**
  String get termsFooter;

  /// No description provided for @invitedBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been invited to join a family. Create an account or log in to continue.'**
  String get invitedBanner;

  /// No description provided for @enterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get enterValidEmail;

  /// No description provided for @enterValidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get enterValidPhone;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least {min} characters'**
  String passwordMinLength(int min);

  /// No description provided for @noInternetError.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Try again.'**
  String get noInternetError;

  /// No description provided for @joinFamily.
  ///
  /// In en, this message translates to:
  /// **'Join Family'**
  String get joinFamily;

  /// No description provided for @createFamily.
  ///
  /// In en, this message translates to:
  /// **'Create Family'**
  String get createFamily;

  /// No description provided for @inviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invite Code'**
  String get inviteCode;

  /// No description provided for @enterInviteCode.
  ///
  /// In en, this message translates to:
  /// **'Enter invite code'**
  String get enterInviteCode;

  /// No description provided for @inviteCodeHelper.
  ///
  /// In en, this message translates to:
  /// **'Ask your family member for the 6-character invite code.'**
  String get inviteCodeHelper;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'App Language'**
  String get language;

  /// No description provided for @systemLanguage.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemLanguage;

  /// No description provided for @russian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get russian;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify Email'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit confirmation code to {email}'**
  String verifyEmailSubtitle(String email);

  /// No description provided for @enterCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter 6-digit code'**
  String get enterCodeLabel;

  /// No description provided for @verifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify & Continue'**
  String get verifyButton;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @resendCodeIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String resendCodeIn(int seconds);

  /// No description provided for @changeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get changeEmail;

  /// No description provided for @invalidCodeError.
  ///
  /// In en, this message translates to:
  /// **'Invalid verification code. Please check and try again.'**
  String get invalidCodeError;

  /// No description provided for @codeExpiredError.
  ///
  /// In en, this message translates to:
  /// **'Code has expired. Please request a new one.'**
  String get codeExpiredError;

  /// No description provided for @tooManyAttemptsError.
  ///
  /// In en, this message translates to:
  /// **'Too many failed attempts. Please request a new code.'**
  String get tooManyAttemptsError;

  /// No description provided for @codeSentSuccess.
  ///
  /// In en, this message translates to:
  /// **'A new code has been sent to your email.'**
  String get codeSentSuccess;

  /// No description provided for @shoppingList.
  ///
  /// In en, this message translates to:
  /// **'Shopping List'**
  String get shoppingList;

  /// No description provided for @tabList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get tabList;

  /// No description provided for @tabStats.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get tabStats;

  /// No description provided for @tabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// No description provided for @toBuySection.
  ///
  /// In en, this message translates to:
  /// **'TO BUY'**
  String get toBuySection;

  /// No description provided for @purchasedSection.
  ///
  /// In en, this message translates to:
  /// **'PURCHASED'**
  String get purchasedSection;

  /// No description provided for @allPurchasedDone.
  ///
  /// In en, this message translates to:
  /// **'All planned items are purchased! 🎉'**
  String get allPurchasedDone;

  /// No description provided for @emptyShoppingListTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping list is empty'**
  String get emptyShoppingListTitle;

  /// No description provided for @emptyShoppingListPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the button below to add your first item.'**
  String get emptyShoppingListPrompt;

  /// No description provided for @addItemButton.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addItemButton;

  /// No description provided for @editItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Item'**
  String get editItemTitle;

  /// No description provided for @addItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addItemTitle;

  /// No description provided for @allStores.
  ///
  /// In en, this message translates to:
  /// **'All Stores'**
  String get allStores;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @filterStoresTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filter stores'**
  String get filterStoresTooltip;

  /// No description provided for @clearPurchased.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearPurchased;

  /// No description provided for @clearPurchasedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear purchased items'**
  String get clearPurchasedTooltip;

  /// No description provided for @toBuyAction.
  ///
  /// In en, this message translates to:
  /// **'To buy'**
  String get toBuyAction;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// No description provided for @deleteItemDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete item?'**
  String get deleteItemDialogTitle;

  /// No description provided for @deleteItemDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'will be deleted from the shopping list.'**
  String get deleteItemDialogMessage;

  /// No description provided for @itemAddedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Item added'**
  String get itemAddedSuccess;

  /// No description provided for @itemUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Item updated'**
  String get itemUpdatedSuccess;

  /// No description provided for @itemDeletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Item deleted'**
  String get itemDeletedSuccess;

  /// No description provided for @purchasedClearedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Purchased items cleared'**
  String get purchasedClearedSuccess;

  /// No description provided for @noPurchasedToClear.
  ///
  /// In en, this message translates to:
  /// **'No purchased items to clear'**
  String get noPurchasedToClear;

  /// No description provided for @myFamily.
  ///
  /// In en, this message translates to:
  /// **'My Family'**
  String get myFamily;

  /// No description provided for @yourFamily.
  ///
  /// In en, this message translates to:
  /// **'Your family'**
  String get yourFamily;

  /// No description provided for @invite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get invite;

  /// No description provided for @familyCreator.
  ///
  /// In en, this message translates to:
  /// **'Family Creator'**
  String get familyCreator;

  /// No description provided for @familyMember.
  ///
  /// In en, this message translates to:
  /// **'Family Member'**
  String get familyMember;

  /// No description provided for @kickMemberDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove from family?'**
  String get kickMemberDialogTitle;

  /// No description provided for @kickMemberDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove «{name}» from the family?'**
  String kickMemberDialogMessage(String name);

  /// No description provided for @kick.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get kick;

  /// No description provided for @memberKickedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Member removed from family'**
  String get memberKickedSuccess;

  /// No description provided for @changeProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changeProfilePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @orChooseAvatar.
  ///
  /// In en, this message translates to:
  /// **'Or choose an avatar:'**
  String get orChooseAvatar;

  /// No description provided for @avatarUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Avatar updated successfully'**
  String get avatarUpdatedSuccess;

  /// No description provided for @avatarSelectedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Avatar selected'**
  String get avatarSelectedSuccess;

  /// No description provided for @signOutButton.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOutButton;

  /// No description provided for @signOutDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign Out?'**
  String get signOutDialogTitle;

  /// No description provided for @signOutDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out of your account?'**
  String get signOutDialogMessage;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOutConfirm;

  /// No description provided for @signingOut.
  ///
  /// In en, this message translates to:
  /// **'Signing out...'**
  String get signingOut;

  /// No description provided for @noFamilyMembersYet.
  ///
  /// In en, this message translates to:
  /// **'No other members in family yet'**
  String get noFamilyMembersYet;

  /// No description provided for @youLabel.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youLabel;

  /// No description provided for @qtySuffix.
  ///
  /// In en, this message translates to:
  /// **'pcs'**
  String get qtySuffix;

  /// No description provided for @inviteFamilyDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite to Family'**
  String get inviteFamilyDialogTitle;

  /// No description provided for @inviteFamilyDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'Send this code to your loved ones so they can join «{name}»:'**
  String inviteFamilyDialogMessage(String name);

  /// No description provided for @copyCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyCodeButton;

  /// No description provided for @closeButton.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeButton;

  /// No description provided for @codeCopiedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Invite code copied: {code}'**
  String codeCopiedSuccess(String code);

  /// No description provided for @budgetAndExpenses.
  ///
  /// In en, this message translates to:
  /// **'Budget & Expenses'**
  String get budgetAndExpenses;

  /// No description provided for @plannedSummary.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get plannedSummary;

  /// No description provided for @purchasedSummary.
  ///
  /// In en, this message translates to:
  /// **'Purchased'**
  String get purchasedSummary;

  /// No description provided for @totalItems.
  ///
  /// In en, this message translates to:
  /// **'Total items'**
  String get totalItems;

  /// No description provided for @byStore.
  ///
  /// In en, this message translates to:
  /// **'By store'**
  String get byStore;

  /// No description provided for @spent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get spent;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sync and purchase reminders'**
  String get notificationsSubtitle;

  /// No description provided for @subscriptionManagement.
  ///
  /// In en, this message translates to:
  /// **'Manage Subscription'**
  String get subscriptionManagement;

  /// No description provided for @subscriptionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Family Premium Plan'**
  String get subscriptionSubtitle;

  /// No description provided for @supportBlock.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get supportBlock;

  /// No description provided for @helpAndFaq.
  ///
  /// In en, this message translates to:
  /// **'Help & FAQ'**
  String get helpAndFaq;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @faqDescription.
  ///
  /// In en, this message translates to:
  /// **'Find answers to frequently asked questions about shared grocery lists and family features.'**
  String get faqDescription;

  /// No description provided for @privacyPolicyDescription.
  ///
  /// In en, this message translates to:
  /// **'Your personal data is securely protected. We do not share your information with third parties.'**
  String get privacyPolicyDescription;

  /// No description provided for @premiumFeatureComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Premium subscription management will be available in the next update.'**
  String get premiumFeatureComingSoon;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
