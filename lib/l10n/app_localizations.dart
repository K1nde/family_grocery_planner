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
  /// **'Sambag'**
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
  /// **'At least 6 characters'**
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

  /// No description provided for @appleAuthLater.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple will be available later'**
  String get appleAuthLater;

  /// No description provided for @termsFooter.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our Terms of Service and Privacy Policy.'**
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

  /// No description provided for @systemLanguageDescription.
  ///
  /// In en, this message translates to:
  /// **'Use device system language'**
  String get systemLanguageDescription;

  /// No description provided for @russian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get russian;

  /// No description provided for @russianLanguageDescription.
  ///
  /// In en, this message translates to:
  /// **'Russian interface language'**
  String get russianLanguageDescription;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @englishLanguageDescription.
  ///
  /// In en, this message translates to:
  /// **'English interface language'**
  String get englishLanguageDescription;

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

  /// No description provided for @pasteAction.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get pasteAction;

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
  /// **'All planned items are purchased'**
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

  /// No description provided for @noFilterResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No items for this filter'**
  String get noFilterResultsTitle;

  /// No description provided for @noFilterResultsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Try selecting other stores or resetting the filter.'**
  String get noFilterResultsPrompt;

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

  /// No description provided for @allStoresDescription.
  ///
  /// In en, this message translates to:
  /// **'Show items from all stores'**
  String get allStoresDescription;

  /// No description provided for @storeItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No items} one{1 item} other{{count} items}}'**
  String storeItemsCount(num count);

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

  /// No description provided for @filterByStore.
  ///
  /// In en, this message translates to:
  /// **'Filter by store'**
  String get filterByStore;

  /// No description provided for @applyFilter.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyFilter;

  /// No description provided for @resetFilter.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetFilter;

  /// No description provided for @resetAll.
  ///
  /// In en, this message translates to:
  /// **'Reset all'**
  String get resetAll;

  /// No description provided for @resetAllTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reset all attributes'**
  String get resetAllTooltip;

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
  /// **'Choose from Gallery'**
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

  /// No description provided for @monthExpenses.
  ///
  /// In en, this message translates to:
  /// **'Spent this month'**
  String get monthExpenses;

  /// No description provided for @currentMonthExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses for {month}'**
  String currentMonthExpenses(String month);

  /// No description provided for @expenseDynamics.
  ///
  /// In en, this message translates to:
  /// **'Expense Dynamics'**
  String get expenseDynamics;

  /// No description provided for @last6Months.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months'**
  String get last6Months;

  /// No description provided for @purchaseCategories.
  ///
  /// In en, this message translates to:
  /// **'Purchase Categories'**
  String get purchaseCategories;

  /// No description provided for @categoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For current month'**
  String get categoriesSubtitle;

  /// No description provided for @purchaseHistory.
  ///
  /// In en, this message translates to:
  /// **'Purchase History'**
  String get purchaseHistory;

  /// No description provided for @allEntries.
  ///
  /// In en, this message translates to:
  /// **'All entries'**
  String get allEntries;

  /// No description provided for @fullHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Purchase History'**
  String get fullHistoryTitle;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @itemsCountShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item} other{{count} items}}'**
  String itemsCountShort(int count);

  /// No description provided for @noPurchasesThisMonth.
  ///
  /// In en, this message translates to:
  /// **'No purchases this month'**
  String get noPurchasesThisMonth;

  /// No description provided for @noPurchaseHistory.
  ///
  /// In en, this message translates to:
  /// **'Purchase history is empty'**
  String get noPurchaseHistory;

  /// No description provided for @noPurchaseHistoryPrompt.
  ///
  /// In en, this message translates to:
  /// **'Purchased items will be recorded here with date and price.'**
  String get noPurchaseHistoryPrompt;

  /// No description provided for @categoryGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get categoryGroceries;

  /// No description provided for @categoryBeverages.
  ///
  /// In en, this message translates to:
  /// **'Beverages'**
  String get categoryBeverages;

  /// No description provided for @categoryHousehold.
  ///
  /// In en, this message translates to:
  /// **'Household'**
  String get categoryHousehold;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @itemsPurchasedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item} other{{count} items}}'**
  String itemsPurchasedCount(int count);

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

  /// No description provided for @familySetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Family in Sambag'**
  String get familySetupTitle;

  /// No description provided for @familySetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a name for your family workspace—afterwards you can invite loved ones to your family.'**
  String get familySetupSubtitle;

  /// No description provided for @familySetupJoinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-character invite code from a family member or scan their QR code.'**
  String get familySetupJoinSubtitle;

  /// No description provided for @createTab.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createTab;

  /// No description provided for @joinTab.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinTab;

  /// No description provided for @familyNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Family name'**
  String get familyNameLabel;

  /// No description provided for @familyNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., The Smith Family'**
  String get familyNameHint;

  /// No description provided for @enterFamilyNameError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a family name'**
  String get enterFamilyNameError;

  /// No description provided for @familyNameMinLengthError.
  ///
  /// In en, this message translates to:
  /// **'Family name must be at least 2 characters'**
  String get familyNameMinLengthError;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get inviteCodeLabel;

  /// No description provided for @inviteCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., K4T9LZ'**
  String get inviteCodeHint;

  /// No description provided for @enterInviteCodeError.
  ///
  /// In en, this message translates to:
  /// **'Please enter invite code'**
  String get enterInviteCodeError;

  /// No description provided for @inviteCodeLengthError.
  ///
  /// In en, this message translates to:
  /// **'Code must be 6 characters'**
  String get inviteCodeLengthError;

  /// No description provided for @createFamilyButton.
  ///
  /// In en, this message translates to:
  /// **'Create family'**
  String get createFamilyButton;

  /// No description provided for @joinFamilyButton.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinFamilyButton;

  /// No description provided for @storeLabel.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get storeLabel;

  /// No description provided for @storeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get storeOther;

  /// No description provided for @itemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemNameLabel;

  /// No description provided for @itemNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Milk'**
  String get itemNameHint;

  /// No description provided for @enterItemNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter item name'**
  String get enterItemNameError;

  /// No description provided for @quantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantityLabel;

  /// No description provided for @enterQuantityError.
  ///
  /// In en, this message translates to:
  /// **'Enter quantity'**
  String get enterQuantityError;

  /// No description provided for @quantityMinError.
  ///
  /// In en, this message translates to:
  /// **'Quantity must be at least 1'**
  String get quantityMinError;

  /// No description provided for @priceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get priceLabel;

  /// No description provided for @priceOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated price (optional)'**
  String get priceOptionalLabel;

  /// No description provided for @noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteLabel;

  /// No description provided for @noteOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptionalLabel;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2% fat, organic'**
  String get noteHint;

  /// No description provided for @saveChangesButton.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChangesButton;

  /// No description provided for @addToListButton.
  ///
  /// In en, this message translates to:
  /// **'Add to list'**
  String get addToListButton;

  /// No description provided for @updateStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update status'**
  String get updateStatusFailed;

  /// No description provided for @addItemFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to add item'**
  String get addItemFailed;

  /// No description provided for @updateItemFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update item'**
  String get updateItemFailed;

  /// No description provided for @clearPurchasedFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear items'**
  String get clearPurchasedFailed;

  /// No description provided for @uploadImageFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload image'**
  String get uploadImageFailed;

  /// No description provided for @kickMemberFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to remove member'**
  String get kickMemberFailed;

  /// No description provided for @joinFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Join Family'**
  String get joinFamilyTitle;

  /// No description provided for @createFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Family'**
  String get createFamilyTitle;

  /// No description provided for @inviteToFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite to Family'**
  String get inviteToFamilyTitle;

  /// No description provided for @estimatedTotal.
  ///
  /// In en, this message translates to:
  /// **'Estimated total'**
  String get estimatedTotal;

  /// No description provided for @itemsWithoutPriceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 item has no price and does not affect the total.} other{{count} items have no price and do not affect the total.}}'**
  String itemsWithoutPriceCount(int count);

  /// No description provided for @storeStatsBreakdown.
  ///
  /// In en, this message translates to:
  /// **'{pending} planned • {purchased} bought'**
  String storeStatsBreakdown(int pending, int purchased);

  /// No description provided for @statsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading statistics'**
  String get statsLoadError;

  /// No description provided for @retryButton.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryButton;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// No description provided for @confirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmLabel;

  /// No description provided for @clearPurchasedDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear purchased items?'**
  String get clearPurchasedDialogTitle;

  /// No description provided for @clearPurchasedDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 purchased item will be removed from the list.} other{{count} purchased items will be removed from the list.}}'**
  String clearPurchasedDialogMessage(int count);

  /// No description provided for @inputModeManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get inputModeManual;

  /// No description provided for @inputModeVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get inputModeVoice;

  /// No description provided for @inputModeScan.
  ///
  /// In en, this message translates to:
  /// **'Scanner'**
  String get inputModeScan;

  /// No description provided for @voiceInputTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice Input'**
  String get voiceInputTitle;

  /// No description provided for @voiceInputPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the microphone and speak your item'**
  String get voiceInputPrompt;

  /// No description provided for @voiceInputExample.
  ///
  /// In en, this message translates to:
  /// **'e.g.: \'Milk 2 packs for \$3 at Walmart, 2% fat\''**
  String get voiceInputExample;

  /// No description provided for @voiceListening.
  ///
  /// In en, this message translates to:
  /// **'Listening to you...'**
  String get voiceListening;

  /// No description provided for @voiceTapToStop.
  ///
  /// In en, this message translates to:
  /// **'Tap to stop recording'**
  String get voiceTapToStop;

  /// No description provided for @voiceParsedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Item parsed successfully!'**
  String get voiceParsedSuccess;

  /// No description provided for @voiceClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get voiceClear;

  /// No description provided for @scanBarcodePrompt.
  ///
  /// In en, this message translates to:
  /// **'Point camera at product barcode'**
  String get scanBarcodePrompt;

  /// No description provided for @scanBarcodeSuccess.
  ///
  /// In en, this message translates to:
  /// **'Product found in catalog!'**
  String get scanBarcodeSuccess;

  /// No description provided for @scanManualPrompt.
  ///
  /// In en, this message translates to:
  /// **'Or enter barcode manually:'**
  String get scanManualPrompt;

  /// No description provided for @scanManualAction.
  ///
  /// In en, this message translates to:
  /// **'Find item'**
  String get scanManualAction;

  /// No description provided for @scanBarcodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'Barcode not found in catalog'**
  String get scanBarcodeNotFound;

  /// No description provided for @scanBarcodeHint.
  ///
  /// In en, this message translates to:
  /// **'Barcode (e.g. 4600123456789)'**
  String get scanBarcodeHint;

  /// No description provided for @simulateScan.
  ///
  /// In en, this message translates to:
  /// **'Sample barcode'**
  String get simulateScan;

  /// No description provided for @storesSettings.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get storesSettings;

  /// No description provided for @storesSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your store list'**
  String get storesSettingsSubtitle;

  /// No description provided for @standardStores.
  ///
  /// In en, this message translates to:
  /// **'Default Stores'**
  String get standardStores;

  /// No description provided for @customStores.
  ///
  /// In en, this message translates to:
  /// **'My Stores'**
  String get customStores;

  /// No description provided for @addCustomStore.
  ///
  /// In en, this message translates to:
  /// **'Add store'**
  String get addCustomStore;

  /// No description provided for @editCustomStore.
  ///
  /// In en, this message translates to:
  /// **'Edit store'**
  String get editCustomStore;

  /// No description provided for @deleteCustomStore.
  ///
  /// In en, this message translates to:
  /// **'Delete store'**
  String get deleteCustomStore;

  /// No description provided for @storeNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Store name'**
  String get storeNameLabel;

  /// No description provided for @storeNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Costco, Target, Trader Joe\'s'**
  String get storeNameHint;

  /// No description provided for @storeAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'This store is already in the list'**
  String get storeAlreadyExists;

  /// No description provided for @deleteStoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \'{name}\'?'**
  String deleteStoreConfirm(String name);

  /// No description provided for @noCustomStoresYet.
  ///
  /// In en, this message translates to:
  /// **'No stores yet'**
  String get noCustomStoresYet;

  /// No description provided for @addCustomStorePrompt.
  ///
  /// In en, this message translates to:
  /// **'Add stores you frequently visit to select them in item cards.'**
  String get addCustomStorePrompt;

  /// No description provided for @storeNameEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Enter store name'**
  String get storeNameEmptyError;

  /// No description provided for @storeIconLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon or Logo'**
  String get storeIconLabel;

  /// No description provided for @chooseBuiltinIcon.
  ///
  /// In en, this message translates to:
  /// **'Choose Icon'**
  String get chooseBuiltinIcon;

  /// No description provided for @removeStorePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removeStorePhoto;

  /// No description provided for @storePhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo selected'**
  String get storePhotoAdded;

  /// No description provided for @notifyItemAdded.
  ///
  /// In en, this message translates to:
  /// **'Item added'**
  String get notifyItemAdded;

  /// No description provided for @notifyItemAddedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts when new items are added to the list'**
  String get notifyItemAddedSubtitle;

  /// No description provided for @notifyItemDeleted.
  ///
  /// In en, this message translates to:
  /// **'Items removed'**
  String get notifyItemDeleted;

  /// No description provided for @notifyItemDeletedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When items are removed from the list'**
  String get notifyItemDeletedSubtitle;

  /// No description provided for @notifyItemEdited.
  ///
  /// In en, this message translates to:
  /// **'Item edited'**
  String get notifyItemEdited;

  /// No description provided for @notifyItemEditedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Changes to item name, price or notes'**
  String get notifyItemEditedSubtitle;

  /// No description provided for @notifyItemStatusChanged.
  ///
  /// In en, this message translates to:
  /// **'Item status changed'**
  String get notifyItemStatusChanged;

  /// No description provided for @notifyItemStatusChangedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Marked as «Purchased» or «To Buy»'**
  String get notifyItemStatusChangedSubtitle;

  /// No description provided for @notifyUserJoinedFamily.
  ///
  /// In en, this message translates to:
  /// **'Member joined family'**
  String get notifyUserJoinedFamily;

  /// No description provided for @notifyUserJoinedFamilySubtitle.
  ///
  /// In en, this message translates to:
  /// **'When a new member joins the family'**
  String get notifyUserJoinedFamilySubtitle;

  /// No description provided for @walmartDescription.
  ///
  /// In en, this message translates to:
  /// **'Major retail chain'**
  String get walmartDescription;

  /// No description provided for @krogerDescription.
  ///
  /// In en, this message translates to:
  /// **'US supermarket chain'**
  String get krogerDescription;

  /// No description provided for @otherStoreDescription.
  ///
  /// In en, this message translates to:
  /// **'Market or any other store'**
  String get otherStoreDescription;

  /// No description provided for @customStoreDescription.
  ///
  /// In en, this message translates to:
  /// **'Custom store'**
  String get customStoreDescription;

  /// No description provided for @defaultStoreBadge.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultStoreBadge;

  /// No description provided for @storeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Store «{name}» deleted'**
  String storeDeleted(String name);

  /// No description provided for @storeUpdated.
  ///
  /// In en, this message translates to:
  /// **'Store «{name}» updated'**
  String storeUpdated(String name);

  /// No description provided for @storeAdded.
  ///
  /// In en, this message translates to:
  /// **'Store «{name}» added'**
  String storeAdded(String name);

  /// No description provided for @itemsAddedCount.
  ///
  /// In en, this message translates to:
  /// **'Added {count, plural, one{{count} item} other{{count} items}}'**
  String itemsAddedCount(int count);

  /// No description provided for @itemPhotoModalTitle.
  ///
  /// In en, this message translates to:
  /// **'Item photo'**
  String get itemPhotoModalTitle;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @defaultItemNameBarcode.
  ///
  /// In en, this message translates to:
  /// **'Item #{code}'**
  String defaultItemNameBarcode(String code);

  /// No description provided for @confirmButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmButton;

  /// No description provided for @invalidEmailError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get invalidEmailError;

  /// No description provided for @emailAlreadyInUseError.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered'**
  String get emailAlreadyInUseError;

  /// No description provided for @weakPasswordError.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get weakPasswordError;

  /// No description provided for @wrongPasswordError.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password'**
  String get wrongPasswordError;

  /// No description provided for @userNotFoundError.
  ///
  /// In en, this message translates to:
  /// **'No account found with this email'**
  String get userNotFoundError;

  /// No description provided for @authFailed.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed. Please try again.'**
  String get authFailed;

  /// No description provided for @tagLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get tagLabel;

  /// No description provided for @noTagLabel.
  ///
  /// In en, this message translates to:
  /// **'No tag'**
  String get noTagLabel;

  /// No description provided for @noStoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Without store'**
  String get noStoreLabel;

  /// No description provided for @filterNoStore.
  ///
  /// In en, this message translates to:
  /// **'Without store'**
  String get filterNoStore;

  /// No description provided for @tagSelectionComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Tag selection coming soon'**
  String get tagSelectionComingSoon;

  /// No description provided for @frequentlyBoughtLabel.
  ///
  /// In en, this message translates to:
  /// **'Frequently bought'**
  String get frequentlyBoughtLabel;

  /// No description provided for @productNotFound.
  ///
  /// In en, this message translates to:
  /// **'Product not found'**
  String get productNotFound;

  /// No description provided for @barcodeSearchingBases.
  ///
  /// In en, this message translates to:
  /// **'Searching databases Kroger, Walmart and Open Food Facts...'**
  String get barcodeSearchingBases;

  /// No description provided for @barcodeNotFoundDetails.
  ///
  /// In en, this message translates to:
  /// **'Product not found in store catalogs. You can enter details manually.'**
  String get barcodeNotFoundDetails;

  /// No description provided for @customSource.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customSource;

  /// No description provided for @itemsFoundCount.
  ///
  /// In en, this message translates to:
  /// **'Found {count, plural, one{1 item} other{{count} items}}'**
  String itemsFoundCount(int count);

  /// No description provided for @allWillBeAdded.
  ///
  /// In en, this message translates to:
  /// **'All will be added'**
  String get allWillBeAdded;

  /// No description provided for @addAllItemsButton.
  ///
  /// In en, this message translates to:
  /// **'Add all {count, plural, one{1 item} other{{count} items}}'**
  String addAllItemsButton(int count);

  /// No description provided for @shoppingListsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping Lists'**
  String get shoppingListsTitle;

  /// No description provided for @createListTitle.
  ///
  /// In en, this message translates to:
  /// **'New List'**
  String get createListTitle;

  /// No description provided for @listNameLabel.
  ///
  /// In en, this message translates to:
  /// **'List Name'**
  String get listNameLabel;

  /// No description provided for @listNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Weekly Groceries'**
  String get listNameHint;

  /// No description provided for @listNameEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a list name'**
  String get listNameEmptyError;

  /// No description provided for @listPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'List Preview'**
  String get listPreviewLabel;

  /// No description provided for @createListButton.
  ///
  /// In en, this message translates to:
  /// **'Create List'**
  String get createListButton;

  /// No description provided for @deleteListAction.
  ///
  /// In en, this message translates to:
  /// **'Delete List'**
  String get deleteListAction;

  /// No description provided for @renameListAction.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameListAction;

  /// No description provided for @deleteListConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete list?'**
  String get deleteListConfirmTitle;

  /// No description provided for @deleteListConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'All items inside this list will also be deleted.'**
  String get deleteListConfirmMessage;

  /// No description provided for @emptyListsTitle.
  ///
  /// In en, this message translates to:
  /// **'No lists yet'**
  String get emptyListsTitle;

  /// No description provided for @emptyListsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the button at the bottom of the screen to create your first shopping list.'**
  String get emptyListsPrompt;

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item} other{{count} items}}'**
  String itemsCount(int count);

  /// No description provided for @oldListName.
  ///
  /// In en, this message translates to:
  /// **'old'**
  String get oldListName;

  /// No description provided for @listCreated.
  ///
  /// In en, this message translates to:
  /// **'List created'**
  String get listCreated;

  /// No description provided for @listUpdated.
  ///
  /// In en, this message translates to:
  /// **'List updated'**
  String get listUpdated;

  /// No description provided for @listDeleted.
  ///
  /// In en, this message translates to:
  /// **'List deleted'**
  String get listDeleted;

  /// No description provided for @saveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAction;

  /// No description provided for @tagsSettings.
  ///
  /// In en, this message translates to:
  /// **'Manage Tags'**
  String get tagsSettings;

  /// No description provided for @tagsSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create and edit item tags'**
  String get tagsSettingsSubtitle;

  /// No description provided for @noCustomTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'No tags created yet'**
  String get noCustomTagsTitle;

  /// No description provided for @noCustomTagsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create tags to group and quickly identify items'**
  String get noCustomTagsSubtitle;

  /// No description provided for @addCustomTag.
  ///
  /// In en, this message translates to:
  /// **'Add Tag'**
  String get addCustomTag;

  /// No description provided for @editCustomTag.
  ///
  /// In en, this message translates to:
  /// **'Edit Tag'**
  String get editCustomTag;

  /// No description provided for @tagNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag Name'**
  String get tagNameLabel;

  /// No description provided for @tagNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Urgent'**
  String get tagNameHint;

  /// No description provided for @tagColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon Color'**
  String get tagColorLabel;

  /// No description provided for @tagPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag Preview'**
  String get tagPreviewLabel;

  /// No description provided for @deleteCustomTag.
  ///
  /// In en, this message translates to:
  /// **'Delete Tag'**
  String get deleteCustomTag;

  /// No description provided for @deleteTagConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete tag \"{name}\"?'**
  String deleteTagConfirm(String name);

  /// No description provided for @tagDeleted.
  ///
  /// In en, this message translates to:
  /// **'Tag \"{name}\" deleted'**
  String tagDeleted(String name);

  /// No description provided for @tagAdded.
  ///
  /// In en, this message translates to:
  /// **'Tag \"{name}\" added'**
  String tagAdded(String name);

  /// No description provided for @tagUpdated.
  ///
  /// In en, this message translates to:
  /// **'Tag \"{name}\" updated'**
  String tagUpdated(String name);

  /// No description provided for @tagNameEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Enter tag name'**
  String get tagNameEmptyError;

  /// No description provided for @tagNameTooLongError.
  ///
  /// In en, this message translates to:
  /// **'Maximum 20 characters'**
  String get tagNameTooLongError;

  /// No description provided for @tagAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'A tag with this name already exists'**
  String get tagAlreadyExists;

  /// No description provided for @selectTagTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Tag'**
  String get selectTagTitle;

  /// No description provided for @createNewTagAction.
  ///
  /// In en, this message translates to:
  /// **'Create new tag'**
  String get createNewTagAction;

  /// No description provided for @manageTagsAction.
  ///
  /// In en, this message translates to:
  /// **'Manage tags'**
  String get manageTagsAction;

  /// No description provided for @filterItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter items'**
  String get filterItemsTitle;

  /// No description provided for @filterTabStore.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get filterTabStore;

  /// No description provided for @filterTabAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get filterTabAuthor;

  /// No description provided for @filterTabTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get filterTabTag;

  /// No description provided for @allAuthors.
  ///
  /// In en, this message translates to:
  /// **'All authors'**
  String get allAuthors;

  /// No description provided for @allTags.
  ///
  /// In en, this message translates to:
  /// **'All tags'**
  String get allTags;

  /// No description provided for @untagged.
  ///
  /// In en, this message translates to:
  /// **'Without tag'**
  String get untagged;

  /// No description provided for @addMoreItemsToggle.
  ///
  /// In en, this message translates to:
  /// **'Add another item'**
  String get addMoreItemsToggle;

  /// No description provided for @addMoreItemsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep form open after adding'**
  String get addMoreItemsSubtitle;

  /// No description provided for @addAndContinueButton.
  ///
  /// In en, this message translates to:
  /// **'Add and continue'**
  String get addAndContinueButton;

  /// No description provided for @itemAddedContinuously.
  ///
  /// In en, this message translates to:
  /// **'Added \"{name}\"'**
  String itemAddedContinuously(String name);

  /// No description provided for @changeListIconAction.
  ///
  /// In en, this message translates to:
  /// **'Change Icon'**
  String get changeListIconAction;

  /// No description provided for @listProgressBought.
  ///
  /// In en, this message translates to:
  /// **'{purchased}/{total} bought'**
  String listProgressBought(int purchased, int total);

  /// No description provided for @listIconTitle.
  ///
  /// In en, this message translates to:
  /// **'List Icon'**
  String get listIconTitle;

  /// No description provided for @newListPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'New list...'**
  String get newListPlaceholder;

  /// No description provided for @editListTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit List'**
  String get editListTitle;

  /// No description provided for @editListAction.
  ///
  /// In en, this message translates to:
  /// **'Edit List'**
  String get editListAction;

  /// No description provided for @filterSectionStores.
  ///
  /// In en, this message translates to:
  /// **'STORES'**
  String get filterSectionStores;

  /// No description provided for @filterSectionTags.
  ///
  /// In en, this message translates to:
  /// **'TAGS'**
  String get filterSectionTags;

  /// No description provided for @filterSectionAuthors.
  ///
  /// In en, this message translates to:
  /// **'AUTHORS'**
  String get filterSectionAuthors;

  /// No description provided for @filterResetAll.
  ///
  /// In en, this message translates to:
  /// **'Reset all'**
  String get filterResetAll;

  /// No description provided for @filterResetSection.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filterResetSection;

  /// No description provided for @filterNoTag.
  ///
  /// In en, this message translates to:
  /// **'No tag'**
  String get filterNoTag;

  /// No description provided for @filterCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Filters: {count}'**
  String filterCountLabel(int count);

  /// No description provided for @filterEmptyOptions.
  ///
  /// In en, this message translates to:
  /// **'No available filters'**
  String get filterEmptyOptions;

  /// No description provided for @allListsScope.
  ///
  /// In en, this message translates to:
  /// **'All lists'**
  String get allListsScope;

  /// No description provided for @statsPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get statsPeriodMonth;

  /// No description provided for @statsPeriodPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get statsPeriodPrevMonth;

  /// No description provided for @statsPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get statsPeriodWeek;

  /// No description provided for @statsPeriodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get statsPeriodAllTime;

  /// No description provided for @statsTotalSpentLabel.
  ///
  /// In en, this message translates to:
  /// **'SPENT'**
  String get statsTotalSpentLabel;

  /// No description provided for @statsPlannedLabel.
  ///
  /// In en, this message translates to:
  /// **'TO BUY'**
  String get statsPlannedLabel;

  /// No description provided for @statsAvgItemPrice.
  ///
  /// In en, this message translates to:
  /// **'AVG PER ITEM'**
  String get statsAvgItemPrice;

  /// No description provided for @statsStoreBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get statsStoreBreakdown;

  /// No description provided for @statsTagBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Categories & Tags'**
  String get statsTagBreakdown;

  /// No description provided for @statsNoDataForPeriod.
  ///
  /// In en, this message translates to:
  /// **'No purchases for this period'**
  String get statsNoDataForPeriod;

  /// No description provided for @statsNoDataPrompt.
  ///
  /// In en, this message translates to:
  /// **'Completed purchases will appear here with price breakdown.'**
  String get statsNoDataPrompt;

  /// No description provided for @statsBoughtItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item bought} other{{count} items bought}}'**
  String statsBoughtItemsCount(int count);

  /// No description provided for @statsPlannedItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item planned} other{{count} items planned}}'**
  String statsPlannedItemsCount(int count);

  /// No description provided for @statsBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Budget'**
  String get statsBudgetTitle;

  /// No description provided for @statsBudgetSetAction.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get statsBudgetSetAction;

  /// No description provided for @statsBudgetEditAction.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get statsBudgetEditAction;

  /// No description provided for @statsBudgetSpentOf.
  ///
  /// In en, this message translates to:
  /// **'Spent {spent} of {budget}'**
  String statsBudgetSpentOf(String spent, String budget);

  /// No description provided for @statsBudgetSpentExceeded.
  ///
  /// In en, this message translates to:
  /// **'Spent {spent} (limit {budget})'**
  String statsBudgetSpentExceeded(String spent, String budget);

  /// No description provided for @statsBudgetRemaining.
  ///
  /// In en, this message translates to:
  /// **'{remaining} left'**
  String statsBudgetRemaining(String remaining);

  /// No description provided for @statsBudgetOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over budget'**
  String statsBudgetOver(String amount);

  /// No description provided for @statsBudgetDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Budget'**
  String get statsBudgetDialogTitle;

  /// No description provided for @statsBudgetDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit, e.g. 500'**
  String get statsBudgetDialogHint;

  /// No description provided for @statsBudgetDialogSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get statsBudgetDialogSave;

  /// No description provided for @statsBudgetDialogRemove.
  ///
  /// In en, this message translates to:
  /// **'Reset Budget'**
  String get statsBudgetDialogRemove;

  /// No description provided for @statsBudgetPacingOnTrack.
  ///
  /// In en, this message translates to:
  /// **'Pacing on track: projected {projected} by month end'**
  String statsBudgetPacingOnTrack(String projected);

  /// No description provided for @statsBudgetPacingWarning.
  ///
  /// In en, this message translates to:
  /// **'High pacing: projected {projected} by month end'**
  String statsBudgetPacingWarning(String projected);

  /// No description provided for @statsBudgetNoBudgetPrompt.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly spending limit to track your family pacing'**
  String get statsBudgetNoBudgetPrompt;

  /// No description provided for @statsInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights & Highlights'**
  String get statsInsightsTitle;

  /// No description provided for @statsTopItemsInsight.
  ///
  /// In en, this message translates to:
  /// **'Top purchases: {items}'**
  String statsTopItemsInsight(String items);

  /// No description provided for @statsPlannedVsSpentInsight.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} more item} other{{count} more items}} planned for {amount}'**
  String statsPlannedVsSpentInsight(int count, String amount);

  /// No description provided for @statsAverageReceiptInsight.
  ///
  /// In en, this message translates to:
  /// **'Average item cost: {amount}'**
  String statsAverageReceiptInsight(String amount);

  /// No description provided for @statsSavingsInsight.
  ///
  /// In en, this message translates to:
  /// **'Shopping with a list keeps you disciplined and avoids impulse purchases'**
  String get statsSavingsInsight;

  /// No description provided for @statsFamilyContributionTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Contribution'**
  String get statsFamilyContributionTitle;

  /// No description provided for @statsFamilyContributionItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String statsFamilyContributionItems(int count);

  /// No description provided for @statsProBadge.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get statsProBadge;

  /// No description provided for @statsProTeaserTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Grocery Intelligence'**
  String get statsProTeaserTitle;

  /// No description provided for @statsProTeaserSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced financial forecasting & store intelligence'**
  String get statsProTeaserSubtitle;

  /// No description provided for @statsProTeaserAction.
  ///
  /// In en, this message translates to:
  /// **'Pro Features'**
  String get statsProTeaserAction;

  /// No description provided for @statsProFeatureExport.
  ///
  /// In en, this message translates to:
  /// **'Export reports to Excel, PDF, and Notion'**
  String get statsProFeatureExport;

  /// No description provided for @statsProFeatureAi.
  ///
  /// In en, this message translates to:
  /// **'AI forecasting for recurring items & savings'**
  String get statsProFeatureAi;

  /// No description provided for @statsProFeaturePriceCompare.
  ///
  /// In en, this message translates to:
  /// **'Cross-store basket price comparison'**
  String get statsProFeaturePriceCompare;

  /// No description provided for @statsProModalTitle.
  ///
  /// In en, this message translates to:
  /// **'Pro Subscription Features'**
  String get statsProModalTitle;

  /// No description provided for @statsProModalClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get statsProModalClose;

  /// No description provided for @statsProModalComingSoon.
  ///
  /// In en, this message translates to:
  /// **'This feature is currently in active development. Coming soon!'**
  String get statsProModalComingSoon;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In en, this message translates to:
  /// **'MY ACCOUNT'**
  String get settingsSectionAccount;

  /// No description provided for @settingsSectionFamily.
  ///
  /// In en, this message translates to:
  /// **'FAMILY WORKSPACE'**
  String get settingsSectionFamily;

  /// No description provided for @settingsSectionCatalogs.
  ///
  /// In en, this message translates to:
  /// **'CATALOGS & DATA'**
  String get settingsSectionCatalogs;

  /// No description provided for @settingsSectionPreferences.
  ///
  /// In en, this message translates to:
  /// **'APP PREFERENCES'**
  String get settingsSectionPreferences;

  /// No description provided for @settingsSectionSupport.
  ///
  /// In en, this message translates to:
  /// **'SUPPORT & ACCOUNT'**
  String get settingsSectionSupport;

  /// No description provided for @changePhotoAction.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhotoAction;

  /// No description provided for @familyRenameAction.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get familyRenameAction;

  /// No description provided for @renameFamilyDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename Family'**
  String get renameFamilyDialogTitle;

  /// No description provided for @renameFamilyDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Family name'**
  String get renameFamilyDialogHint;

  /// No description provided for @renameFamilyDialogSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get renameFamilyDialogSave;

  /// No description provided for @familyRenamedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Family name updated'**
  String get familyRenamedSuccess;

  /// No description provided for @familyInviteCodeChip.
  ///
  /// In en, this message translates to:
  /// **'Code: {code}'**
  String familyInviteCodeChip(String code);

  /// No description provided for @familyInviteCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite code copied'**
  String get familyInviteCodeCopied;

  /// No description provided for @customStoresCountBadge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} store} other{{count} stores}}'**
  String customStoresCountBadge(int count);

  /// No description provided for @customTagsCountBadge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} tag} other{{count} tags}}'**
  String customTagsCountBadge(int count);

  /// No description provided for @planBadgePro.
  ///
  /// In en, this message translates to:
  /// **'PRO'**
  String get planBadgePro;

  /// No description provided for @planBadgeFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get planBadgeFree;

  /// No description provided for @appVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersionLabel(String version);

  /// No description provided for @settingsItemTagsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Categories & color markers'**
  String get settingsItemTagsSubtitle;

  /// No description provided for @settingsItemLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Interface language'**
  String get settingsItemLanguageSubtitle;

  /// No description provided for @settingsItemProSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export reports & smart insights'**
  String get settingsItemProSubtitle;

  /// No description provided for @groupingNoGroups.
  ///
  /// In en, this message translates to:
  /// **'No groups'**
  String get groupingNoGroups;

  /// No description provided for @groupingNoGrouping.
  ///
  /// In en, this message translates to:
  /// **'No grouping'**
  String get groupingNoGrouping;

  /// No description provided for @groupingByTags.
  ///
  /// In en, this message translates to:
  /// **'By tags'**
  String get groupingByTags;

  /// No description provided for @groupingByStores.
  ///
  /// In en, this message translates to:
  /// **'By stores'**
  String get groupingByStores;

  /// No description provided for @detailsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get detailsTooltip;

  /// No description provided for @listsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading lists'**
  String get listsLoadError;

  /// No description provided for @itemsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading items'**
  String get itemsLoadError;

  /// No description provided for @notificationFamilyMember.
  ///
  /// In en, this message translates to:
  /// **'Family member'**
  String get notificationFamilyMember;

  /// No description provided for @notificationItemAdded.
  ///
  /// In en, this message translates to:
  /// **'{author} added an item'**
  String notificationItemAdded(String author);

  /// No description provided for @notificationItemDeleted.
  ///
  /// In en, this message translates to:
  /// **'{author} removed an item'**
  String notificationItemDeleted(String author);

  /// No description provided for @notificationItemEdited.
  ///
  /// In en, this message translates to:
  /// **'{author} edited an item'**
  String notificationItemEdited(String author);

  /// No description provided for @notificationItemPurchased.
  ///
  /// In en, this message translates to:
  /// **'{author} bought an item'**
  String notificationItemPurchased(String author);

  /// No description provided for @notificationItemRestored.
  ///
  /// In en, this message translates to:
  /// **'{author} restored item to list'**
  String notificationItemRestored(String author);

  /// No description provided for @notificationUserJoined.
  ///
  /// In en, this message translates to:
  /// **'{author} joined the family!'**
  String notificationUserJoined(String author);

  /// No description provided for @todaySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s summary'**
  String get todaySummaryTitle;

  /// No description provided for @todayActiveLists.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} active list} other{{count} active lists}}'**
  String todayActiveLists(int count);

  /// No description provided for @todayToBuyCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} to buy} other{{count} to buy}}'**
  String todayToBuyCount(int count);

  /// No description provided for @todaySummaryAllDone.
  ///
  /// In en, this message translates to:
  /// **'All shopping for today is done'**
  String get todaySummaryAllDone;

  /// No description provided for @todayProgressText.
  ///
  /// In en, this message translates to:
  /// **'{bought} of {total} bought'**
  String todayProgressText(int bought, int total);

  /// No description provided for @archiveAction.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archiveAction;

  /// No description provided for @unarchiveAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get unarchiveAction;

  /// No description provided for @archiveAllAction.
  ///
  /// In en, this message translates to:
  /// **'Archive all'**
  String get archiveAllAction;

  /// No description provided for @archivedListsTitle.
  ///
  /// In en, this message translates to:
  /// **'Archived lists'**
  String get archivedListsTitle;

  /// No description provided for @archivedListsCount.
  ///
  /// In en, this message translates to:
  /// **'Archive ({count})'**
  String archivedListsCount(int count);

  /// No description provided for @archivedListsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive is empty'**
  String get archivedListsEmptyTitle;

  /// No description provided for @archivedListsEmptyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Completed shopping lists will appear here'**
  String get archivedListsEmptyPrompt;

  /// No description provided for @listsArchivedSuccess.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} list moved to archive} other{{count} lists moved to archive}}'**
  String listsArchivedSuccess(int count);

  /// No description provided for @listArchivedSuccess.
  ///
  /// In en, this message translates to:
  /// **'List moved to archive'**
  String get listArchivedSuccess;

  /// No description provided for @listRestoredSuccess.
  ///
  /// In en, this message translates to:
  /// **'List restored from archive'**
  String get listRestoredSuccess;

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// No description provided for @deletePermanentlyAction.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get deletePermanentlyAction;

  /// No description provided for @deletePermanentlyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this list permanently? This action cannot be undone.'**
  String get deletePermanentlyConfirm;

  /// No description provided for @archiveListAction.
  ///
  /// In en, this message translates to:
  /// **'Archive list'**
  String get archiveListAction;

  /// No description provided for @archivedOnDate.
  ///
  /// In en, this message translates to:
  /// **'Archived on {date}'**
  String archivedOnDate(String date);

  /// No description provided for @listTotalPrefix.
  ///
  /// In en, this message translates to:
  /// **'Total:'**
  String get listTotalPrefix;

  /// No description provided for @offlineSyncStatus.
  ///
  /// In en, this message translates to:
  /// **'Offline · changes saved on device'**
  String get offlineSyncStatus;

  /// No description provided for @syncingStatus.
  ///
  /// In en, this message translates to:
  /// **'Syncing changes…'**
  String get syncingStatus;

  /// No description provided for @shareInviteLinkButton.
  ///
  /// In en, this message translates to:
  /// **'Share invite link'**
  String get shareInviteLinkButton;

  /// No description provided for @shareInviteMessage.
  ///
  /// In en, this message translates to:
  /// **'Join our family «{familyName}» in Sambag!\n\nOpen link: {link}\nOr enter invite code: {code}'**
  String shareInviteMessage(String familyName, String code, String link);

  /// No description provided for @scanQrToJoinHint.
  ///
  /// In en, this message translates to:
  /// **'Scan with camera to join without typing the code'**
  String get scanQrToJoinHint;

  /// No description provided for @scanQrInviteButton.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get scanQrInviteButton;

  /// No description provided for @scanQrInviteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan Family QR Code'**
  String get scanQrInviteDialogTitle;

  /// No description provided for @scanQrInviteDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR code on a family member\'s screen'**
  String get scanQrInviteDialogHint;

  /// No description provided for @inviteViaLinkOrQr.
  ///
  /// In en, this message translates to:
  /// **'Invite via link or QR'**
  String get inviteViaLinkOrQr;

  /// No description provided for @inviteLinkCopiedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Invite link copied'**
  String get inviteLinkCopiedSuccess;

  /// No description provided for @invalidQrInviteError.
  ///
  /// In en, this message translates to:
  /// **'QR code does not contain a valid family invite'**
  String get invalidQrInviteError;

  /// No description provided for @leaveFamilyAction.
  ///
  /// In en, this message translates to:
  /// **'Leave family'**
  String get leaveFamilyAction;

  /// No description provided for @leaveFamilyConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveFamilyConfirmButton;

  /// No description provided for @leaveFamilyDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave family?'**
  String get leaveFamilyDialogTitle;

  /// No description provided for @leaveFamilyDialogMessageMember.
  ///
  /// In en, this message translates to:
  /// **'You will leave «{familyName}». Afterwards, you can create your own family or join another one by link or QR code.'**
  String leaveFamilyDialogMessageMember(String familyName);

  /// No description provided for @leaveFamilyDialogMessageCreatorWithMembers.
  ///
  /// In en, this message translates to:
  /// **'You will leave «{familyName}», and creator rights will be transferred to another family member.'**
  String leaveFamilyDialogMessageCreatorWithMembers(String familyName);

  /// No description provided for @leaveFamilyDialogMessageCreatorAlone.
  ///
  /// In en, this message translates to:
  /// **'You are the only member of «{familyName}». Leaving will delete this family, and you can create a new one or join another.'**
  String leaveFamilyDialogMessageCreatorAlone(String familyName);

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordLink;

  /// No description provided for @resetPasswordDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPasswordDialogTitle;

  /// No description provided for @resetPasswordDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'We will send a password reset link to {email}.'**
  String resetPasswordDialogMessage(String email);

  /// No description provided for @resetPasswordSendButton.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get resetPasswordSendButton;

  /// No description provided for @resetPasswordSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset email sent to {email}.'**
  String resetPasswordSent(String email);

  /// No description provided for @familyAuthRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to continue.'**
  String get familyAuthRequired;

  /// No description provided for @familyCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create family. Please try again.'**
  String get familyCreateFailed;

  /// No description provided for @familyJoinInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-character invite code.'**
  String get familyJoinInvalidCode;

  /// No description provided for @familyInviteNotFound.
  ///
  /// In en, this message translates to:
  /// **'Invite code not found. Check the code and try again.'**
  String get familyInviteNotFound;

  /// No description provided for @familyAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'You\'re already part of this family.'**
  String get familyAlreadyMember;

  /// No description provided for @familyJoinFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not join family. Try again.'**
  String get familyJoinFailed;

  /// No description provided for @unexpectedError.
  ///
  /// In en, this message translates to:
  /// **'Unexpected error occurred. Please try again.'**
  String get unexpectedError;

  /// No description provided for @activityItemPieces.
  ///
  /// In en, this message translates to:
  /// **'{count} pcs'**
  String activityItemPieces(int count);

  /// No description provided for @stapleMilk.
  ///
  /// In en, this message translates to:
  /// **'Milk'**
  String get stapleMilk;

  /// No description provided for @stapleBread.
  ///
  /// In en, this message translates to:
  /// **'Bread'**
  String get stapleBread;

  /// No description provided for @stapleEggs.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get stapleEggs;

  /// No description provided for @stapleCheese.
  ///
  /// In en, this message translates to:
  /// **'Cheese'**
  String get stapleCheese;

  /// No description provided for @stapleApples.
  ///
  /// In en, this message translates to:
  /// **'Apples'**
  String get stapleApples;

  /// No description provided for @stapleBananas.
  ///
  /// In en, this message translates to:
  /// **'Bananas'**
  String get stapleBananas;

  /// No description provided for @stapleChicken.
  ///
  /// In en, this message translates to:
  /// **'Chicken breast'**
  String get stapleChicken;

  /// No description provided for @stapleTea.
  ///
  /// In en, this message translates to:
  /// **'Black tea'**
  String get stapleTea;

  /// No description provided for @stapleCoffee.
  ///
  /// In en, this message translates to:
  /// **'Ground coffee'**
  String get stapleCoffee;

  /// No description provided for @staplePasta.
  ///
  /// In en, this message translates to:
  /// **'Pasta'**
  String get staplePasta;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update profile. Try again.'**
  String get profileUpdateFailed;

  /// No description provided for @familyUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update family name. Try again.'**
  String get familyUpdateFailed;

  /// No description provided for @socialProviderGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get socialProviderGoogle;

  /// No description provided for @socialProviderApple.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get socialProviderApple;

  /// No description provided for @welcomeSkipButton.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get welcomeSkipButton;

  /// No description provided for @welcomeNextButton.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get welcomeNextButton;

  /// No description provided for @welcomeGetStartedButton.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get welcomeGetStartedButton;

  /// No description provided for @welcomeStepIndicator.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String welcomeStepIndicator(int current, int total);

  /// No description provided for @welcomeSlide1Badge.
  ///
  /// In en, this message translates to:
  /// **'FAMILY SYNC'**
  String get welcomeSlide1Badge;

  /// No description provided for @welcomeSlide1Title.
  ///
  /// In en, this message translates to:
  /// **'One shared grocery list for the whole family'**
  String get welcomeSlide1Title;

  /// No description provided for @welcomeSlide1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Creating an account sets up your private family workspace. Invite loved ones to your family—your shopping list syncs instantly across all devices.'**
  String get welcomeSlide1Subtitle;

  /// No description provided for @welcomeSlide1Feature1.
  ///
  /// In en, this message translates to:
  /// **'Instant real-time sync across family members'**
  String get welcomeSlide1Feature1;

  /// No description provided for @welcomeSlide1Feature2.
  ///
  /// In en, this message translates to:
  /// **'See who added each item and what is already bought'**
  String get welcomeSlide1Feature2;

  /// No description provided for @welcomeSlide2Badge.
  ///
  /// In en, this message translates to:
  /// **'SMART CATALOGS'**
  String get welcomeSlide2Badge;

  /// No description provided for @welcomeSlide2Title.
  ///
  /// In en, this message translates to:
  /// **'Stores, tags, and barcodes in the cloud'**
  String get welcomeSlide2Title;

  /// No description provided for @welcomeSlide2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Add items by voice or barcode scanner and sort them by store. Your account keeps your lists, custom stores, and tags backed up on any phone.'**
  String get welcomeSlide2Subtitle;

  /// No description provided for @welcomeSlide2Feature1.
  ///
  /// In en, this message translates to:
  /// **'Voice input and barcode scanner (Walmart, Kroger & more)'**
  String get welcomeSlide2Feature1;

  /// No description provided for @welcomeSlide2Feature2.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup for your custom stores, tags, and archive'**
  String get welcomeSlide2Feature2;

  /// No description provided for @welcomeSlide3Badge.
  ///
  /// In en, this message translates to:
  /// **'FAMILY BUDGET'**
  String get welcomeSlide3Badge;

  /// No description provided for @welcomeSlide3Title.
  ///
  /// In en, this message translates to:
  /// **'Clear budget tracking and purchase history'**
  String get welcomeSlide3Title;

  /// No description provided for @welcomeSlide3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Know your estimated checkout total before heading to the store, track monthly family spending limits, and view contribution insights.'**
  String get welcomeSlide3Subtitle;

  /// No description provided for @welcomeSlide3Feature1.
  ///
  /// In en, this message translates to:
  /// **'Checkout estimates by store and monthly budget pacing'**
  String get welcomeSlide3Feature1;

  /// No description provided for @welcomeSlide3Feature2.
  ///
  /// In en, this message translates to:
  /// **'Clear spending analytics and family member contributions'**
  String get welcomeSlide3Feature2;

  /// No description provided for @onboardingItemSwipeRightTitle.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to mark as purchased'**
  String get onboardingItemSwipeRightTitle;

  /// No description provided for @onboardingItemSwipeRightNote.
  ///
  /// In en, this message translates to:
  /// **'The item will move to the Purchased section below'**
  String get onboardingItemSwipeRightNote;

  /// No description provided for @onboardingItemSwipeRightTag.
  ///
  /// In en, this message translates to:
  /// **'Swipe →'**
  String get onboardingItemSwipeRightTag;

  /// No description provided for @onboardingItemSwipeLeftTitle.
  ///
  /// In en, this message translates to:
  /// **'Swipe left to delete a card'**
  String get onboardingItemSwipeLeftTitle;

  /// No description provided for @onboardingItemSwipeLeftNote.
  ///
  /// In en, this message translates to:
  /// **'You can undo deletion right after swiping'**
  String get onboardingItemSwipeLeftNote;

  /// No description provided for @onboardingItemSwipeLeftTag.
  ///
  /// In en, this message translates to:
  /// **'← Swipe'**
  String get onboardingItemSwipeLeftTag;

  /// No description provided for @onboardingItemTapDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tap any card to edit details'**
  String get onboardingItemTapDetailsTitle;

  /// No description provided for @onboardingItemTapDetailsNote.
  ///
  /// In en, this message translates to:
  /// **'Set price, store, tag, note, or photo'**
  String get onboardingItemTapDetailsNote;

  /// No description provided for @onboardingItemTapDetailsTag.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get onboardingItemTapDetailsTag;

  /// No description provided for @onboardingItemAddBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Add items using the bottom bar'**
  String get onboardingItemAddBarTitle;

  /// No description provided for @onboardingItemAddBarNote.
  ///
  /// In en, this message translates to:
  /// **'Quick text input, barcode scanner, or voice'**
  String get onboardingItemAddBarNote;

  /// No description provided for @onboardingItemAddBarTag.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get onboardingItemAddBarTag;

  /// No description provided for @defaultTagUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get defaultTagUrgent;

  /// No description provided for @defaultTagDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get defaultTagDairy;

  /// No description provided for @defaultTagProduce.
  ///
  /// In en, this message translates to:
  /// **'Produce'**
  String get defaultTagProduce;

  /// No description provided for @defaultTagBakery.
  ///
  /// In en, this message translates to:
  /// **'Bakery'**
  String get defaultTagBakery;

  /// No description provided for @defaultTagHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get defaultTagHome;

  /// No description provided for @defaultStoreWalmart.
  ///
  /// In en, this message translates to:
  /// **'Walmart'**
  String get defaultStoreWalmart;

  /// No description provided for @defaultStoreKroger.
  ///
  /// In en, this message translates to:
  /// **'Kroger'**
  String get defaultStoreKroger;

  /// No description provided for @defaultStoreTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get defaultStoreTarget;

  /// No description provided for @defaultStoreCostco.
  ///
  /// In en, this message translates to:
  /// **'Costco'**
  String get defaultStoreCostco;

  /// No description provided for @defaultStoreAldi.
  ///
  /// In en, this message translates to:
  /// **'Aldi'**
  String get defaultStoreAldi;

  /// No description provided for @defaultStorePublix.
  ///
  /// In en, this message translates to:
  /// **'Publix'**
  String get defaultStorePublix;

  /// No description provided for @defaultStoreSafeway.
  ///
  /// In en, this message translates to:
  /// **'Safeway'**
  String get defaultStoreSafeway;

  /// No description provided for @defaultStoreMagnit.
  ///
  /// In en, this message translates to:
  /// **'Magnit'**
  String get defaultStoreMagnit;

  /// No description provided for @defaultStoreLenta.
  ///
  /// In en, this message translates to:
  /// **'Lenta'**
  String get defaultStoreLenta;

  /// No description provided for @defaultStoreVkusVill.
  ///
  /// In en, this message translates to:
  /// **'VkusVill'**
  String get defaultStoreVkusVill;

  /// No description provided for @defaultStoreAuchan.
  ///
  /// In en, this message translates to:
  /// **'Auchan'**
  String get defaultStoreAuchan;

  /// No description provided for @defaultStoreDixy.
  ///
  /// In en, this message translates to:
  /// **'Dixy'**
  String get defaultStoreDixy;

  /// No description provided for @defaultStoreOkey.
  ///
  /// In en, this message translates to:
  /// **'O\'KEY'**
  String get defaultStoreOkey;

  /// No description provided for @createListTabEmpty.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get createListTabEmpty;

  /// No description provided for @createListTabRecipe.
  ///
  /// In en, this message translates to:
  /// **'From recipe'**
  String get createListTabRecipe;

  /// No description provided for @recipeInputSectionLabel.
  ///
  /// In en, this message translates to:
  /// **'RECIPE LINK OR TEXT'**
  String get recipeInputSectionLabel;

  /// No description provided for @recipeInputHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a recipe link or copy-paste ingredient text…'**
  String get recipeInputHint;

  /// No description provided for @recipePasteAction.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get recipePasteAction;

  /// No description provided for @recipeClearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get recipeClearAction;

  /// No description provided for @recipeExtractButton.
  ///
  /// In en, this message translates to:
  /// **'Extract ingredients'**
  String get recipeExtractButton;

  /// No description provided for @recipeReextractButton.
  ///
  /// In en, this message translates to:
  /// **'Re-extract'**
  String get recipeReextractButton;

  /// No description provided for @recipeParsingStatus.
  ///
  /// In en, this message translates to:
  /// **'Analyzing recipe…'**
  String get recipeParsingStatus;

  /// No description provided for @recipeParsedBadgeAi.
  ///
  /// In en, this message translates to:
  /// **'Parsed with AI'**
  String get recipeParsedBadgeAi;

  /// No description provided for @recipeParsedBadgeLocal.
  ///
  /// In en, this message translates to:
  /// **'Parsed locally'**
  String get recipeParsedBadgeLocal;

  /// No description provided for @recipeIngredientsHeader.
  ///
  /// In en, this message translates to:
  /// **'INGREDIENTS ({selected} of {total})'**
  String recipeIngredientsHeader(int selected, int total);

  /// No description provided for @recipeSelectAllAction.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get recipeSelectAllAction;

  /// No description provided for @recipeDeselectAllAction.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get recipeDeselectAllAction;

  /// No description provided for @recipeCreateWithCountButton.
  ///
  /// In en, this message translates to:
  /// **'Create list ({count})'**
  String recipeCreateWithCountButton(int count);

  /// No description provided for @recipeAddCustomIngredientHint.
  ///
  /// In en, this message translates to:
  /// **'Add an ingredient manually…'**
  String get recipeAddCustomIngredientHint;

  /// No description provided for @recipeInputEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Paste a recipe link or text'**
  String get recipeInputEmptyError;

  /// No description provided for @recipeNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Could not open this link. Copy the recipe text and paste it here.'**
  String get recipeNetworkError;

  /// No description provided for @recipeSiteBlockedError.
  ///
  /// In en, this message translates to:
  /// **'This site blocks automatic loading — paste the recipe text'**
  String get recipeSiteBlockedError;

  /// No description provided for @recipeNoIngredientsError.
  ///
  /// In en, this message translates to:
  /// **'No ingredients found. Try pasting ingredients line by line.'**
  String get recipeNoIngredientsError;

  /// No description provided for @recipeSelectAtLeastOneError.
  ///
  /// In en, this message translates to:
  /// **'Select at least one ingredient'**
  String get recipeSelectAtLeastOneError;

  /// No description provided for @recipeDefaultListTitle.
  ///
  /// In en, this message translates to:
  /// **'Recipe'**
  String get recipeDefaultListTitle;

  /// No description provided for @listCreatedWithItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{List created · {count} item added} other{List created · {count} items added}}'**
  String listCreatedWithItems(int count);

  /// No description provided for @currencySettingTitle.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencySettingTitle;

  /// No description provided for @currencySettingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prices and budget display'**
  String get currencySettingSubtitle;

  /// No description provided for @currencyPickerNote.
  ///
  /// In en, this message translates to:
  /// **'Shared display symbol for the whole family without converting amounts'**
  String get currencyPickerNote;

  /// No description provided for @currencyUsdName.
  ///
  /// In en, this message translates to:
  /// **'US Dollar'**
  String get currencyUsdName;

  /// No description provided for @currencyEurName.
  ///
  /// In en, this message translates to:
  /// **'Euro'**
  String get currencyEurName;

  /// No description provided for @currencyRubName.
  ///
  /// In en, this message translates to:
  /// **'Russian Ruble'**
  String get currencyRubName;

  /// No description provided for @currencyGbpName.
  ///
  /// In en, this message translates to:
  /// **'British Pound'**
  String get currencyGbpName;

  /// No description provided for @currencyCnyName.
  ///
  /// In en, this message translates to:
  /// **'Chinese Yuan'**
  String get currencyCnyName;

  /// No description provided for @currencyJpyName.
  ///
  /// In en, this message translates to:
  /// **'Japanese Yen'**
  String get currencyJpyName;

  /// No description provided for @currencyChfName.
  ///
  /// In en, this message translates to:
  /// **'Swiss Franc'**
  String get currencyChfName;

  /// No description provided for @currencyCadName.
  ///
  /// In en, this message translates to:
  /// **'Canadian Dollar'**
  String get currencyCadName;

  /// No description provided for @invitePrivacyHiddenTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite hidden'**
  String get invitePrivacyHiddenTitle;

  /// No description provided for @switchFamilyDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch family?'**
  String get switchFamilyDialogTitle;

  /// No description provided for @switchFamilyMemberMessage.
  ///
  /// In en, this message translates to:
  /// **'Joining with code {code} will remove you from your current family and switch you to the new one.'**
  String switchFamilyMemberMessage(String code);

  /// No description provided for @switchFamilySoleMemberMessage.
  ///
  /// In en, this message translates to:
  /// **'You are the only member of your current family. Joining with code {code} will delete your current family and switch you to the new one.'**
  String switchFamilySoleMemberMessage(String code);

  /// No description provided for @switchFamilyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Switch family'**
  String get switchFamilyConfirm;

  /// No description provided for @openSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettingsAction;

  /// No description provided for @microphonePermissionDeniedError.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is disabled. Allow microphone and speech recognition in Settings, or type items below.'**
  String get microphonePermissionDeniedError;

  /// No description provided for @voiceRecognitionUnavailableError.
  ///
  /// In en, this message translates to:
  /// **'Voice recognition is unavailable on this device. You can type items below.'**
  String get voiceRecognitionUnavailableError;

  /// No description provided for @cameraPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera access required'**
  String get cameraPermissionDeniedTitle;

  /// No description provided for @cameraPermissionDeniedBarcodeHint.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access in Settings, or enter the barcode manually below.'**
  String get cameraPermissionDeniedBarcodeHint;

  /// No description provided for @cameraPermissionDeniedQrHint.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access in Settings to scan a family invite QR code.'**
  String get cameraPermissionDeniedQrHint;

  /// No description provided for @cameraUnavailableError.
  ///
  /// In en, this message translates to:
  /// **'Camera is unavailable on this device.'**
  String get cameraUnavailableError;

  /// No description provided for @photoPermissionDeniedError.
  ///
  /// In en, this message translates to:
  /// **'Photo access is denied. Allow camera or photo library access in Settings.'**
  String get photoPermissionDeniedError;

  /// No description provided for @createListFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create list'**
  String get createListFailed;

  /// No description provided for @updateListFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update list'**
  String get updateListFailed;

  /// No description provided for @deleteListFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete list'**
  String get deleteListFailed;

  /// No description provided for @defaultUserFallback.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get defaultUserFallback;

  /// No description provided for @storeNameTooLongError.
  ///
  /// In en, this message translates to:
  /// **'Maximum 24 characters'**
  String get storeNameTooLongError;

  /// No description provided for @unsavedChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get unsavedChangesTitle;

  /// No description provided for @unsavedChangesMessage.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Are you sure you want to leave without saving?'**
  String get unsavedChangesMessage;

  /// No description provided for @discardChangesButton.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardChangesButton;

  /// No description provided for @keepEditingButton.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditingButton;

  /// No description provided for @pushNotificationsDisabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Push notifications are off'**
  String get pushNotificationsDisabledTitle;

  /// No description provided for @pushNotificationsDeniedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications in device Settings to get updates when the app is closed.'**
  String get pushNotificationsDeniedSubtitle;

  /// No description provided for @pushNotificationsPromptSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enable background alerts so you never miss family updates while shopping.'**
  String get pushNotificationsPromptSubtitle;

  /// No description provided for @enablePushNotificationsButton.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enablePushNotificationsButton;

  /// No description provided for @themeSettingTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get themeSettingTitle;

  /// No description provided for @themeSettingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Light, dark, or system theme'**
  String get themeSettingSubtitle;

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// No description provided for @themeModeSystemDescription.
  ///
  /// In en, this message translates to:
  /// **'Matches your device settings'**
  String get themeModeSystemDescription;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeLightDescription.
  ///
  /// In en, this message translates to:
  /// **'Classic Notion light canvas'**
  String get themeModeLightDescription;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @themeModeDarkDescription.
  ///
  /// In en, this message translates to:
  /// **'Comfortable low-light palette'**
  String get themeModeDarkDescription;

  /// No description provided for @searchItemsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search items'**
  String get searchItemsTooltip;

  /// No description provided for @searchItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Search in list...'**
  String get searchItemsHint;

  /// No description provided for @clearSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearchTooltip;

  /// No description provided for @clearSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearchAction;

  /// No description provided for @noSearchResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get noSearchResultsTitle;

  /// No description provided for @noSearchResultsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Try a different query or clear search'**
  String get noSearchResultsPrompt;

  /// No description provided for @frequentPurchasesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Buy again'**
  String get frequentPurchasesSectionTitle;

  /// No description provided for @frequentPurchasesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap to add to this list'**
  String get frequentPurchasesSubtitle;

  /// No description provided for @frequentPurchaseAdded.
  ///
  /// In en, this message translates to:
  /// **'Added: {name}'**
  String frequentPurchaseAdded(String name);

  /// No description provided for @showMoreDaysAction.
  ///
  /// In en, this message translates to:
  /// **'Show more ({count})'**
  String showMoreDaysAction(int count);

  /// No description provided for @loadMoreButton.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMoreButton;

  /// No description provided for @splashProfileLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your profile. Check your connection and try again.'**
  String get splashProfileLoadError;

  /// No description provided for @routeNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get routeNotFoundTitle;

  /// No description provided for @routeNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'This link is invalid or no longer available.'**
  String get routeNotFoundMessage;

  /// No description provided for @goHomeButton.
  ///
  /// In en, this message translates to:
  /// **'Go to home'**
  String get goHomeButton;

  /// No description provided for @torchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle flashlight'**
  String get torchTooltip;

  /// No description provided for @archivedListBanner.
  ///
  /// In en, this message translates to:
  /// **'This list is archived'**
  String get archivedListBanner;

  /// No description provided for @resetFiltersAction.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get resetFiltersAction;

  /// No description provided for @settingsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load profile settings. Check your connection and try again.'**
  String get settingsLoadError;

  /// No description provided for @deleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccountButton;

  /// No description provided for @deleteAccountDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Account?'**
  String get deleteAccountDialogTitle;

  /// No description provided for @deleteAccountDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'Your profile, settings, and account will be permanently deleted. If you are the only member of your family workspace, all its lists and data will also be removed. This action cannot be undone.'**
  String get deleteAccountDialogMessage;

  /// No description provided for @deleteAccountConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get deleteAccountConfirmButton;

  /// No description provided for @deleteAccountPasswordPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter your password to confirm account deletion'**
  String get deleteAccountPasswordPrompt;

  /// No description provided for @deleteAccountPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get deleteAccountPasswordHint;

  /// No description provided for @deleteAccountReauthButton.
  ///
  /// In en, this message translates to:
  /// **'Continue & Delete'**
  String get deleteAccountReauthButton;

  /// No description provided for @deleteAccountReauthCancelled.
  ///
  /// In en, this message translates to:
  /// **'Verification was cancelled. Account was not deleted.'**
  String get deleteAccountReauthCancelled;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete account. Please try again.'**
  String get deleteAccountFailed;

  /// No description provided for @deleteAccountSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted.'**
  String get deleteAccountSuccess;

  /// No description provided for @rotateInviteCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Reset code'**
  String get rotateInviteCodeButton;

  /// No description provided for @rotateInviteCodeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset invite code?'**
  String get rotateInviteCodeDialogTitle;

  /// No description provided for @rotateInviteCodeDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'The previous invite code and QR link will stop working immediately. Existing family members will stay in the workspace.'**
  String get rotateInviteCodeDialogMessage;

  /// No description provided for @rotateInviteCodeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Generate new code'**
  String get rotateInviteCodeConfirm;

  /// No description provided for @rotateInviteCodeSuccess.
  ///
  /// In en, this message translates to:
  /// **'New invite code: {code}'**
  String rotateInviteCodeSuccess(String code);

  /// No description provided for @rotateInviteCodeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reset invite code. Please try again.'**
  String get rotateInviteCodeFailed;

  /// No description provided for @currencyChangeBudgetDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Change family currency?'**
  String get currencyChangeBudgetDialogTitle;

  /// No description provided for @currencyChangeBudgetDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'Existing item prices and your monthly budget ({budget}) will not be automatically converted to {currency}. Would you like to reset the monthly budget or keep its current numeric value?'**
  String currencyChangeBudgetDialogMessage(String budget, String currency);

  /// No description provided for @currencyChangeResetBudgetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset budget & switch'**
  String get currencyChangeResetBudgetAction;

  /// No description provided for @currencyChangeKeepBudgetAction.
  ///
  /// In en, this message translates to:
  /// **'Keep number & switch'**
  String get currencyChangeKeepBudgetAction;

  /// No description provided for @statsMixedCurrenciesNotice.
  ///
  /// In en, this message translates to:
  /// **'Multiple currencies in period (not converted): {breakdown}'**
  String statsMixedCurrenciesNotice(String breakdown);

  /// No description provided for @updateBudgetFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save monthly budget. Please try again.'**
  String get updateBudgetFailed;

  /// No description provided for @familyActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete family action. Please try again.'**
  String get familyActionFailed;

  /// No description provided for @backButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backButtonTooltip;

  /// No description provided for @decreaseQuantityTooltip.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get decreaseQuantityTooltip;

  /// No description provided for @increaseQuantityTooltip.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get increaseQuantityTooltip;

  /// No description provided for @clearStoreTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear store'**
  String get clearStoreTooltip;

  /// No description provided for @clearTagTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear tag'**
  String get clearTagTooltip;

  /// No description provided for @editListNameTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rename list'**
  String get editListNameTooltip;

  /// No description provided for @inviteQrCodeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Family invite QR code'**
  String get inviteQrCodeSemantics;

  /// No description provided for @avatarOptionSemantics.
  ///
  /// In en, this message translates to:
  /// **'Avatar {number}'**
  String avatarOptionSemantics(int number);

  /// No description provided for @tagColorOptionSemantics.
  ///
  /// In en, this message translates to:
  /// **'Color {number}'**
  String tagColorOptionSemantics(int number);

  /// No description provided for @verificationCodeFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit verification code'**
  String get verificationCodeFieldLabel;

  /// No description provided for @duplicateListAction.
  ///
  /// In en, this message translates to:
  /// **'Duplicate list'**
  String get duplicateListAction;

  /// No description provided for @listCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String listCopyName(String name);

  /// No description provided for @listDuplicatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'List duplicated: {name}'**
  String listDuplicatedSuccess(String name);

  /// No description provided for @duplicateListFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not duplicate list'**
  String get duplicateListFailed;

  /// No description provided for @listActionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'List actions'**
  String get listActionsTooltip;

  /// No description provided for @exportChecklistAction.
  ///
  /// In en, this message translates to:
  /// **'Export checklist'**
  String get exportChecklistAction;

  /// No description provided for @checklistCopiedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Checklist copied to clipboard'**
  String get checklistCopiedSuccess;

  /// No description provided for @checklistEmptyExport.
  ///
  /// In en, this message translates to:
  /// **'No items in this list yet'**
  String get checklistEmptyExport;

  /// No description provided for @scanReceiptAction.
  ///
  /// In en, this message translates to:
  /// **'Scan receipt (OCR)'**
  String get scanReceiptAction;

  /// No description provided for @receiptPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan receipt'**
  String get receiptPickerTitle;

  /// No description provided for @receiptPickerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Take a photo or choose a receipt image to match items and fill prices'**
  String get receiptPickerSubtitle;

  /// No description provided for @receiptFromCamera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get receiptFromCamera;

  /// No description provided for @receiptFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get receiptFromGallery;

  /// No description provided for @receiptScanningStatus.
  ///
  /// In en, this message translates to:
  /// **'Recognizing receipt...'**
  String get receiptScanningStatus;

  /// No description provided for @receiptReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt items'**
  String get receiptReviewTitle;

  /// No description provided for @receiptMatchedBadge.
  ///
  /// In en, this message translates to:
  /// **'In list'**
  String get receiptMatchedBadge;

  /// No description provided for @receiptNewBadge.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get receiptNewBadge;

  /// No description provided for @receiptApplyButton.
  ///
  /// In en, this message translates to:
  /// **'Apply ({count})'**
  String receiptApplyButton(int count);

  /// No description provided for @receiptAppliedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Updated {updated} and added {added} items from receipt'**
  String receiptAppliedSuccess(int updated, int added);

  /// No description provided for @receiptEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Could not recognize items on this receipt'**
  String get receiptEmptyError;

  /// No description provided for @receiptScanFailed.
  ///
  /// In en, this message translates to:
  /// **'Receipt recognition failed. Try a clearer photo.'**
  String get receiptScanFailed;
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
