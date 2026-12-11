// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Sambag';

  @override
  String get welcomeTitle => 'Welcome!';

  @override
  String get welcomeSubtitle =>
      'Start planning grocery shopping together today';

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
  String get passwordHint => 'At least 6 characters';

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
  String get appleAuthLater => 'Sign in with Apple will be available later';

  @override
  String get termsFooter =>
      'By continuing, you agree to our Terms of Service and Privacy Policy.';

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
  String get language => 'App Language';

  @override
  String get systemLanguage => 'System default';

  @override
  String get systemLanguageDescription => 'Use device system language';

  @override
  String get russian => 'Russian';

  @override
  String get russianLanguageDescription => 'Russian interface language';

  @override
  String get english => 'English';

  @override
  String get englishLanguageDescription => 'English interface language';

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

  @override
  String get pasteAction => 'Paste';

  @override
  String get shoppingList => 'Shopping List';

  @override
  String get tabList => 'List';

  @override
  String get tabStats => 'Statistics';

  @override
  String get tabProfile => 'Profile';

  @override
  String get toBuySection => 'TO BUY';

  @override
  String get purchasedSection => 'PURCHASED';

  @override
  String get allPurchasedDone => 'All planned items are purchased';

  @override
  String get emptyShoppingListTitle => 'Shopping list is empty';

  @override
  String get emptyShoppingListPrompt =>
      'Tap the button below to add your first item.';

  @override
  String get noFilterResultsTitle => 'No items for this filter';

  @override
  String get noFilterResultsPrompt =>
      'Try selecting other stores or resetting the filter.';

  @override
  String get addItemButton => 'Add Item';

  @override
  String get editItemTitle => 'Edit Item';

  @override
  String get addItemTitle => 'Add Item';

  @override
  String get allStores => 'All Stores';

  @override
  String get allStoresDescription => 'Show items from all stores';

  @override
  String storeItemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'No items',
    );
    return '$_temp0';
  }

  @override
  String get filter => 'Filter';

  @override
  String get filterStoresTooltip => 'Filter stores';

  @override
  String get filterByStore => 'Filter by store';

  @override
  String get applyFilter => 'Apply';

  @override
  String get resetFilter => 'Reset';

  @override
  String get resetAll => 'Reset all';

  @override
  String get resetAllTooltip => 'Reset all attributes';

  @override
  String get clearPurchased => 'Clear';

  @override
  String get clearPurchasedTooltip => 'Clear purchased items';

  @override
  String get toBuyAction => 'To buy';

  @override
  String get deleteAction => 'Delete';

  @override
  String get deleteItemDialogTitle => 'Delete item?';

  @override
  String get deleteItemDialogMessage =>
      'will be deleted from the shopping list.';

  @override
  String get itemAddedSuccess => 'Item added';

  @override
  String get itemUpdatedSuccess => 'Item updated';

  @override
  String get itemDeletedSuccess => 'Item deleted';

  @override
  String get purchasedClearedSuccess => 'Purchased items cleared';

  @override
  String get noPurchasedToClear => 'No purchased items to clear';

  @override
  String get myFamily => 'My Family';

  @override
  String get yourFamily => 'Your family';

  @override
  String get invite => 'Invite';

  @override
  String get familyCreator => 'Family Creator';

  @override
  String get familyMember => 'Family Member';

  @override
  String get kickMemberDialogTitle => 'Remove from family?';

  @override
  String kickMemberDialogMessage(String name) {
    return 'Are you sure you want to remove «$name» from the family?';
  }

  @override
  String get kick => 'Remove';

  @override
  String get memberKickedSuccess => 'Member removed from family';

  @override
  String get changeProfilePhoto => 'Change profile photo';

  @override
  String get chooseFromGallery => 'Choose from Gallery';

  @override
  String get orChooseAvatar => 'Or choose an avatar:';

  @override
  String get avatarUpdatedSuccess => 'Avatar updated successfully';

  @override
  String get avatarSelectedSuccess => 'Avatar selected';

  @override
  String get signOutButton => 'Sign Out';

  @override
  String get signOutDialogTitle => 'Sign Out?';

  @override
  String get signOutDialogMessage =>
      'Are you sure you want to sign out of your account?';

  @override
  String get signOutConfirm => 'Sign Out';

  @override
  String get signingOut => 'Signing out...';

  @override
  String get noFamilyMembersYet => 'No other members in family yet';

  @override
  String get youLabel => 'You';

  @override
  String get qtySuffix => 'pcs';

  @override
  String get inviteFamilyDialogTitle => 'Invite to Family';

  @override
  String inviteFamilyDialogMessage(String name) {
    return 'Send this code to your loved ones so they can join «$name»:';
  }

  @override
  String get copyCodeButton => 'Copy';

  @override
  String get closeButton => 'Close';

  @override
  String codeCopiedSuccess(String code) {
    return 'Invite code copied: $code';
  }

  @override
  String get budgetAndExpenses => 'Budget & Expenses';

  @override
  String get monthExpenses => 'Spent this month';

  @override
  String currentMonthExpenses(String month) {
    return 'Expenses for $month';
  }

  @override
  String get expenseDynamics => 'Expense Dynamics';

  @override
  String get last6Months => 'Last 6 months';

  @override
  String get purchaseCategories => 'Purchase Categories';

  @override
  String get categoriesSubtitle => 'For current month';

  @override
  String get purchaseHistory => 'Purchase History';

  @override
  String get allEntries => 'All entries';

  @override
  String get fullHistoryTitle => 'Purchase History';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String itemsCountShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get noPurchasesThisMonth => 'No purchases this month';

  @override
  String get noPurchaseHistory => 'Purchase history is empty';

  @override
  String get noPurchaseHistoryPrompt =>
      'Purchased items will be recorded here with date and price.';

  @override
  String get categoryGroceries => 'Groceries';

  @override
  String get categoryBeverages => 'Beverages';

  @override
  String get categoryHousehold => 'Household';

  @override
  String get categoryOther => 'Other';

  @override
  String itemsPurchasedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get plannedSummary => 'Planned';

  @override
  String get purchasedSummary => 'Purchased';

  @override
  String get totalItems => 'Total items';

  @override
  String get byStore => 'By store';

  @override
  String get spent => 'Spent';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsSubtitle => 'Sync and purchase reminders';

  @override
  String get subscriptionManagement => 'Manage Subscription';

  @override
  String get subscriptionSubtitle => 'Family Premium Plan';

  @override
  String get supportBlock => 'Support';

  @override
  String get helpAndFaq => 'Help & FAQ';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get faqDescription =>
      'Find answers to frequently asked questions about shared grocery lists and family features.';

  @override
  String get privacyPolicyDescription =>
      'Your personal data is securely protected. We do not share your information with third parties.';

  @override
  String get premiumFeatureComingSoon =>
      'Premium subscription management will be available in the next update.';

  @override
  String get familySetupTitle => 'Your Family in Sambag';

  @override
  String get familySetupSubtitle =>
      'Choose a name for your family workspace—afterwards you can invite loved ones to your family.';

  @override
  String get familySetupJoinSubtitle =>
      'Enter the 6-character invite code from a family member or scan their QR code.';

  @override
  String get createTab => 'Create';

  @override
  String get joinTab => 'Join';

  @override
  String get familyNameLabel => 'Family name';

  @override
  String get familyNameHint => 'e.g., The Smith Family';

  @override
  String get enterFamilyNameError => 'Please enter a family name';

  @override
  String get familyNameMinLengthError =>
      'Family name must be at least 2 characters';

  @override
  String get inviteCodeLabel => 'Invite code';

  @override
  String get inviteCodeHint => 'e.g., K4T9LZ';

  @override
  String get enterInviteCodeError => 'Please enter invite code';

  @override
  String get inviteCodeLengthError => 'Code must be 6 characters';

  @override
  String get createFamilyButton => 'Create family';

  @override
  String get joinFamilyButton => 'Join';

  @override
  String get storeLabel => 'Store';

  @override
  String get storeOther => 'Other';

  @override
  String get itemNameLabel => 'Item name';

  @override
  String get itemNameHint => 'e.g. Milk';

  @override
  String get enterItemNameError => 'Enter item name';

  @override
  String get quantityLabel => 'Quantity';

  @override
  String get enterQuantityError => 'Enter quantity';

  @override
  String get quantityMinError => 'Quantity must be at least 1';

  @override
  String get priceLabel => 'Price';

  @override
  String get priceOptionalLabel => 'Estimated price (optional)';

  @override
  String get noteLabel => 'Note';

  @override
  String get noteOptionalLabel => 'Note (optional)';

  @override
  String get noteHint => 'e.g. 2% fat, organic';

  @override
  String get saveChangesButton => 'Save changes';

  @override
  String get addToListButton => 'Add to list';

  @override
  String get updateStatusFailed => 'Failed to update status';

  @override
  String get addItemFailed => 'Failed to add item';

  @override
  String get updateItemFailed => 'Failed to update item';

  @override
  String get clearPurchasedFailed => 'Failed to clear items';

  @override
  String get uploadImageFailed => 'Failed to upload image';

  @override
  String get kickMemberFailed => 'Failed to remove member';

  @override
  String get joinFamilyTitle => 'Join Family';

  @override
  String get createFamilyTitle => 'Create Family';

  @override
  String get inviteToFamilyTitle => 'Invite to Family';

  @override
  String get estimatedTotal => 'Estimated total';

  @override
  String itemsWithoutPriceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items have no price and do not affect the total.',
      one: '1 item has no price and does not affect the total.',
    );
    return '$_temp0';
  }

  @override
  String storeStatsBreakdown(int pending, int purchased) {
    return '$pending planned • $purchased bought';
  }

  @override
  String get statsLoadError => 'Error loading statistics';

  @override
  String get retryButton => 'Retry';

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String get confirmLabel => 'Confirm';

  @override
  String get clearPurchasedDialogTitle => 'Clear purchased items?';

  @override
  String clearPurchasedDialogMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count purchased items will be removed from the list.',
      one: '1 purchased item will be removed from the list.',
    );
    return '$_temp0';
  }

  @override
  String get inputModeManual => 'Manual';

  @override
  String get inputModeVoice => 'Voice';

  @override
  String get inputModeScan => 'Scanner';

  @override
  String get voiceInputTitle => 'Voice Input';

  @override
  String get voiceInputPrompt => 'Tap the microphone and speak your item';

  @override
  String get voiceInputExample =>
      'e.g.: \'Milk 2 packs for \$3 at Walmart, 2% fat\'';

  @override
  String get voiceListening => 'Listening to you...';

  @override
  String get voiceTapToStop => 'Tap to stop recording';

  @override
  String get voiceParsedSuccess => 'Item parsed successfully!';

  @override
  String get voiceClear => 'Clear';

  @override
  String get scanBarcodePrompt => 'Point camera at product barcode';

  @override
  String get scanBarcodeSuccess => 'Product found in catalog!';

  @override
  String get scanManualPrompt => 'Or enter barcode manually:';

  @override
  String get scanManualAction => 'Find item';

  @override
  String get scanBarcodeNotFound => 'Barcode not found in catalog';

  @override
  String get scanBarcodeHint => 'Barcode (e.g. 4600123456789)';

  @override
  String get simulateScan => 'Sample barcode';

  @override
  String get storesSettings => 'Stores';

  @override
  String get storesSettingsSubtitle => 'Manage your store list';

  @override
  String get standardStores => 'Default Stores';

  @override
  String get customStores => 'My Stores';

  @override
  String get addCustomStore => 'Add store';

  @override
  String get editCustomStore => 'Edit store';

  @override
  String get deleteCustomStore => 'Delete store';

  @override
  String get storeNameLabel => 'Store name';

  @override
  String get storeNameHint => 'e.g. Costco, Target, Trader Joe\'s';

  @override
  String get storeAlreadyExists => 'This store is already in the list';

  @override
  String deleteStoreConfirm(String name) {
    return 'Are you sure you want to delete \'$name\'?';
  }

  @override
  String get noCustomStoresYet => 'No stores yet';

  @override
  String get addCustomStorePrompt =>
      'Add stores you frequently visit to select them in item cards.';

  @override
  String get storeNameEmptyError => 'Enter store name';

  @override
  String get storeIconLabel => 'Icon or Logo';

  @override
  String get chooseBuiltinIcon => 'Choose Icon';

  @override
  String get removeStorePhoto => 'Remove photo';

  @override
  String get storePhotoAdded => 'Photo selected';

  @override
  String get notifyItemAdded => 'Item added';

  @override
  String get notifyItemAddedSubtitle =>
      'Alerts when new items are added to the list';

  @override
  String get notifyItemDeleted => 'Items removed';

  @override
  String get notifyItemDeletedSubtitle =>
      'When items are removed from the list';

  @override
  String get notifyItemEdited => 'Item edited';

  @override
  String get notifyItemEditedSubtitle => 'Changes to item name, price or notes';

  @override
  String get notifyItemStatusChanged => 'Item status changed';

  @override
  String get notifyItemStatusChangedSubtitle =>
      'Marked as «Purchased» or «To Buy»';

  @override
  String get notifyUserJoinedFamily => 'Member joined family';

  @override
  String get notifyUserJoinedFamilySubtitle =>
      'When a new member joins the family';

  @override
  String get walmartDescription => 'Major retail chain';

  @override
  String get krogerDescription => 'US supermarket chain';

  @override
  String get otherStoreDescription => 'Market or any other store';

  @override
  String get customStoreDescription => 'Custom store';

  @override
  String get defaultStoreBadge => 'Default';

  @override
  String storeDeleted(String name) {
    return 'Store «$name» deleted';
  }

  @override
  String storeUpdated(String name) {
    return 'Store «$name» updated';
  }

  @override
  String storeAdded(String name) {
    return 'Store «$name» added';
  }

  @override
  String itemsAddedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return 'Added $_temp0';
  }

  @override
  String get itemPhotoModalTitle => 'Item photo';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String defaultItemNameBarcode(String code) {
    return 'Item #$code';
  }

  @override
  String get confirmButton => 'Confirm';

  @override
  String get invalidEmailError => 'Enter a valid email address';

  @override
  String get emailAlreadyInUseError => 'This email is already registered';

  @override
  String get weakPasswordError => 'Password must be at least 6 characters';

  @override
  String get wrongPasswordError => 'Incorrect email or password';

  @override
  String get userNotFoundError => 'No account found with this email';

  @override
  String get authFailed => 'Authentication failed. Please try again.';

  @override
  String get tagLabel => 'Tag';

  @override
  String get noTagLabel => 'No tag';

  @override
  String get noStoreLabel => 'Without store';

  @override
  String get filterNoStore => 'Without store';

  @override
  String get tagSelectionComingSoon => 'Tag selection coming soon';

  @override
  String get frequentlyBoughtLabel => 'Frequently bought';

  @override
  String get productNotFound => 'Product not found';

  @override
  String get barcodeSearchingBases =>
      'Searching databases Kroger, Walmart and Open Food Facts...';

  @override
  String get barcodeNotFoundDetails =>
      'Product not found in store catalogs. You can enter details manually.';

  @override
  String get customSource => 'Custom';

  @override
  String itemsFoundCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return 'Found $_temp0';
  }

  @override
  String get allWillBeAdded => 'All will be added';

  @override
  String addAllItemsButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return 'Add all $_temp0';
  }

  @override
  String get shoppingListsTitle => 'Shopping Lists';

  @override
  String get createListTitle => 'New List';

  @override
  String get listNameLabel => 'List Name';

  @override
  String get listNameHint => 'e.g., Weekly Groceries';

  @override
  String get listNameEmptyError => 'Please enter a list name';

  @override
  String get listPreviewLabel => 'List Preview';

  @override
  String get createListButton => 'Create List';

  @override
  String get deleteListAction => 'Delete List';

  @override
  String get renameListAction => 'Rename';

  @override
  String get deleteListConfirmTitle => 'Delete list?';

  @override
  String get deleteListConfirmMessage =>
      'All items inside this list will also be deleted.';

  @override
  String get emptyListsTitle => 'No lists yet';

  @override
  String get emptyListsPrompt =>
      'Tap the button at the bottom of the screen to create your first shopping list.';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get oldListName => 'old';

  @override
  String get listCreated => 'List created';

  @override
  String get listUpdated => 'List updated';

  @override
  String get listDeleted => 'List deleted';

  @override
  String get saveAction => 'Save';

  @override
  String get tagsSettings => 'Manage Tags';

  @override
  String get tagsSettingsSubtitle => 'Create and edit item tags';

  @override
  String get noCustomTagsTitle => 'No tags created yet';

  @override
  String get noCustomTagsSubtitle =>
      'Create tags to group and quickly identify items';

  @override
  String get addCustomTag => 'Add Tag';

  @override
  String get editCustomTag => 'Edit Tag';

  @override
  String get tagNameLabel => 'Tag Name';

  @override
  String get tagNameHint => 'e.g. Urgent';

  @override
  String get tagColorLabel => 'Icon Color';

  @override
  String get tagPreviewLabel => 'Tag Preview';

  @override
  String get deleteCustomTag => 'Delete Tag';

  @override
  String deleteTagConfirm(String name) {
    return 'Are you sure you want to delete tag \"$name\"?';
  }

  @override
  String tagDeleted(String name) {
    return 'Tag \"$name\" deleted';
  }

  @override
  String tagAdded(String name) {
    return 'Tag \"$name\" added';
  }

  @override
  String tagUpdated(String name) {
    return 'Tag \"$name\" updated';
  }

  @override
  String get tagNameEmptyError => 'Enter tag name';

  @override
  String get tagNameTooLongError => 'Maximum 20 characters';

  @override
  String get tagAlreadyExists => 'A tag with this name already exists';

  @override
  String get selectTagTitle => 'Select Tag';

  @override
  String get createNewTagAction => 'Create new tag';

  @override
  String get manageTagsAction => 'Manage tags';

  @override
  String get filterItemsTitle => 'Filter items';

  @override
  String get filterTabStore => 'Store';

  @override
  String get filterTabAuthor => 'Author';

  @override
  String get filterTabTag => 'Tag';

  @override
  String get allAuthors => 'All authors';

  @override
  String get allTags => 'All tags';

  @override
  String get untagged => 'Without tag';

  @override
  String get addMoreItemsToggle => 'Add another item';

  @override
  String get addMoreItemsSubtitle => 'Keep form open after adding';

  @override
  String get addAndContinueButton => 'Add and continue';

  @override
  String itemAddedContinuously(String name) {
    return 'Added \"$name\"';
  }

  @override
  String get changeListIconAction => 'Change Icon';

  @override
  String listProgressBought(int purchased, int total) {
    return '$purchased/$total bought';
  }

  @override
  String get listIconTitle => 'List Icon';

  @override
  String get newListPlaceholder => 'New list...';

  @override
  String get editListTitle => 'Edit List';

  @override
  String get editListAction => 'Edit List';

  @override
  String get filterSectionStores => 'STORES';

  @override
  String get filterSectionTags => 'TAGS';

  @override
  String get filterSectionAuthors => 'AUTHORS';

  @override
  String get filterResetAll => 'Reset all';

  @override
  String get filterResetSection => 'Reset';

  @override
  String get filterNoTag => 'No tag';

  @override
  String filterCountLabel(int count) {
    return 'Filters: $count';
  }

  @override
  String get filterEmptyOptions => 'No available filters';

  @override
  String get allListsScope => 'All lists';

  @override
  String get statsPeriodMonth => 'This month';

  @override
  String get statsPeriodPrevMonth => 'Last month';

  @override
  String get statsPeriodWeek => 'Last 7 days';

  @override
  String get statsPeriodAllTime => 'All time';

  @override
  String get statsTotalSpentLabel => 'SPENT';

  @override
  String get statsPlannedLabel => 'TO BUY';

  @override
  String get statsAvgItemPrice => 'AVG PER ITEM';

  @override
  String get statsStoreBreakdown => 'Stores';

  @override
  String get statsTagBreakdown => 'Categories & Tags';

  @override
  String get statsNoDataForPeriod => 'No purchases for this period';

  @override
  String get statsNoDataPrompt =>
      'Completed purchases will appear here with price breakdown.';

  @override
  String statsBoughtItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items bought',
      one: '$count item bought',
    );
    return '$_temp0';
  }

  @override
  String statsPlannedItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items planned',
      one: '$count item planned',
    );
    return '$_temp0';
  }

  @override
  String get statsBudgetTitle => 'Family Budget';

  @override
  String get statsBudgetSetAction => 'Set';

  @override
  String get statsBudgetEditAction => 'Edit';

  @override
  String statsBudgetSpentOf(String spent, String budget) {
    return 'Spent $spent of $budget';
  }

  @override
  String statsBudgetSpentExceeded(String spent, String budget) {
    return 'Spent $spent (limit $budget)';
  }

  @override
  String statsBudgetRemaining(String remaining) {
    return '$remaining left';
  }

  @override
  String statsBudgetOver(String amount) {
    return '$amount over budget';
  }

  @override
  String get statsBudgetDialogTitle => 'Monthly Budget';

  @override
  String get statsBudgetDialogHint => 'Monthly limit, e.g. 500';

  @override
  String get statsBudgetDialogSave => 'Save';

  @override
  String get statsBudgetDialogRemove => 'Reset Budget';

  @override
  String statsBudgetPacingOnTrack(String projected) {
    return 'Pacing on track: projected $projected by month end';
  }

  @override
  String statsBudgetPacingWarning(String projected) {
    return 'High pacing: projected $projected by month end';
  }

  @override
  String get statsBudgetNoBudgetPrompt =>
      'Set a monthly spending limit to track your family pacing';

  @override
  String get statsInsightsTitle => 'Insights & Highlights';

  @override
  String statsTopItemsInsight(String items) {
    return 'Top purchases: $items';
  }

  @override
  String statsPlannedVsSpentInsight(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more items',
      one: '$count more item',
    );
    return '$_temp0 planned for $amount';
  }

  @override
  String statsAverageReceiptInsight(String amount) {
    return 'Average item cost: $amount';
  }

  @override
  String get statsSavingsInsight =>
      'Shopping with a list keeps you disciplined and avoids impulse purchases';

  @override
  String get statsFamilyContributionTitle => 'Family Contribution';

  @override
  String statsFamilyContributionItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get statsProBadge => 'Pro';

  @override
  String get statsProTeaserTitle => 'Family Grocery Intelligence';

  @override
  String get statsProTeaserSubtitle =>
      'Advanced financial forecasting & store intelligence';

  @override
  String get statsProTeaserAction => 'Pro Features';

  @override
  String get statsProFeatureExport =>
      'Export reports to Excel, PDF, and Notion';

  @override
  String get statsProFeatureAi =>
      'AI forecasting for recurring items & savings';

  @override
  String get statsProFeaturePriceCompare =>
      'Cross-store basket price comparison';

  @override
  String get statsProModalTitle => 'Pro Subscription Features';

  @override
  String get statsProModalClose => 'Close';

  @override
  String get statsProModalComingSoon =>
      'This feature is currently in active development. Coming soon!';

  @override
  String get settingsSectionAccount => 'MY ACCOUNT';

  @override
  String get settingsSectionFamily => 'FAMILY WORKSPACE';

  @override
  String get settingsSectionCatalogs => 'CATALOGS & DATA';

  @override
  String get settingsSectionPreferences => 'APP PREFERENCES';

  @override
  String get settingsSectionSupport => 'SUPPORT & ACCOUNT';

  @override
  String get changePhotoAction => 'Change photo';

  @override
  String get familyRenameAction => 'Rename';

  @override
  String get renameFamilyDialogTitle => 'Rename Family';

  @override
  String get renameFamilyDialogHint => 'Family name';

  @override
  String get renameFamilyDialogSave => 'Save';

  @override
  String get familyRenamedSuccess => 'Family name updated';

  @override
  String familyInviteCodeChip(String code) {
    return 'Code: $code';
  }

  @override
  String get familyInviteCodeCopied => 'Invite code copied';

  @override
  String customStoresCountBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stores',
      one: '$count store',
    );
    return '$_temp0';
  }

  @override
  String customTagsCountBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tags',
      one: '$count tag',
    );
    return '$_temp0';
  }

  @override
  String get planBadgePro => 'PRO';

  @override
  String get planBadgeFree => 'Free';

  @override
  String appVersionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get settingsItemTagsSubtitle => 'Categories & color markers';

  @override
  String get settingsItemLanguageSubtitle => 'Interface language';

  @override
  String get settingsItemProSubtitle => 'Export reports & smart insights';

  @override
  String get groupingNoGroups => 'No groups';

  @override
  String get groupingNoGrouping => 'No grouping';

  @override
  String get groupingByTags => 'By tags';

  @override
  String get groupingByStores => 'By stores';

  @override
  String get detailsTooltip => 'Details';

  @override
  String get listsLoadError => 'Error loading lists';

  @override
  String get itemsLoadError => 'Error loading items';

  @override
  String get notificationFamilyMember => 'Family member';

  @override
  String notificationItemAdded(String author) {
    return '$author added an item';
  }

  @override
  String notificationItemDeleted(String author) {
    return '$author removed an item';
  }

  @override
  String notificationItemEdited(String author) {
    return '$author edited an item';
  }

  @override
  String notificationItemPurchased(String author) {
    return '$author bought an item';
  }

  @override
  String notificationItemRestored(String author) {
    return '$author restored item to list';
  }

  @override
  String notificationUserJoined(String author) {
    return '$author joined the family!';
  }

  @override
  String get todaySummaryTitle => 'Today\'s summary';

  @override
  String todayActiveLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active lists',
      one: '$count active list',
    );
    return '$_temp0';
  }

  @override
  String todayToBuyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count to buy',
      one: '$count to buy',
    );
    return '$_temp0';
  }

  @override
  String get todaySummaryAllDone => 'All shopping for today is done';

  @override
  String todayProgressText(int bought, int total) {
    return '$bought of $total bought';
  }

  @override
  String get archiveAction => 'Archive';

  @override
  String get unarchiveAction => 'Restore';

  @override
  String get archiveAllAction => 'Archive all';

  @override
  String get archivedListsTitle => 'Archived lists';

  @override
  String archivedListsCount(int count) {
    return 'Archive ($count)';
  }

  @override
  String get archivedListsEmptyTitle => 'Archive is empty';

  @override
  String get archivedListsEmptyPrompt =>
      'Completed shopping lists will appear here';

  @override
  String listsArchivedSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lists moved to archive',
      one: '$count list moved to archive',
    );
    return '$_temp0';
  }

  @override
  String get listArchivedSuccess => 'List moved to archive';

  @override
  String get listRestoredSuccess => 'List restored from archive';

  @override
  String get undoAction => 'Undo';

  @override
  String get deletePermanentlyAction => 'Delete permanently';

  @override
  String get deletePermanentlyConfirm =>
      'Delete this list permanently? This action cannot be undone.';

  @override
  String get archiveListAction => 'Archive list';

  @override
  String archivedOnDate(String date) {
    return 'Archived on $date';
  }

  @override
  String get listTotalPrefix => 'Total:';

  @override
  String get offlineSyncStatus => 'Offline · changes saved on device';

  @override
  String get syncingStatus => 'Syncing changes…';

  @override
  String get shareInviteLinkButton => 'Share invite link';

  @override
  String shareInviteMessage(String familyName, String code, String link) {
    return 'Join our family «$familyName» in Sambag!\n\nOpen link: $link\nOr enter invite code: $code';
  }

  @override
  String get scanQrToJoinHint =>
      'Scan with camera to join without typing the code';

  @override
  String get scanQrInviteButton => 'Scan QR code';

  @override
  String get scanQrInviteDialogTitle => 'Scan Family QR Code';

  @override
  String get scanQrInviteDialogHint =>
      'Point the camera at the QR code on a family member\'s screen';

  @override
  String get inviteViaLinkOrQr => 'Invite via link or QR';

  @override
  String get inviteLinkCopiedSuccess => 'Invite link copied';

  @override
  String get invalidQrInviteError =>
      'QR code does not contain a valid family invite';

  @override
  String get leaveFamilyAction => 'Leave family';

  @override
  String get leaveFamilyConfirmButton => 'Leave';

  @override
  String get leaveFamilyDialogTitle => 'Leave family?';

  @override
  String leaveFamilyDialogMessageMember(String familyName) {
    return 'You will leave «$familyName». Afterwards, you can create your own family or join another one by link or QR code.';
  }

  @override
  String leaveFamilyDialogMessageCreatorWithMembers(String familyName) {
    return 'You will leave «$familyName», and creator rights will be transferred to another family member.';
  }

  @override
  String leaveFamilyDialogMessageCreatorAlone(String familyName) {
    return 'You are the only member of «$familyName». Leaving will delete this family, and you can create a new one or join another.';
  }

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get resetPasswordDialogTitle => 'Reset password';

  @override
  String resetPasswordDialogMessage(String email) {
    return 'We will send a password reset link to $email.';
  }

  @override
  String get resetPasswordSendButton => 'Send link';

  @override
  String resetPasswordSent(String email) {
    return 'Password reset email sent to $email.';
  }

  @override
  String get familyAuthRequired => 'Please sign in to continue.';

  @override
  String get familyCreateFailed => 'Could not create family. Please try again.';

  @override
  String get familyJoinInvalidCode => 'Enter the 6-character invite code.';

  @override
  String get familyInviteNotFound =>
      'Invite code not found. Check the code and try again.';

  @override
  String get familyAlreadyMember => 'You\'re already part of this family.';

  @override
  String get familyJoinFailed => 'Could not join family. Try again.';

  @override
  String get unexpectedError => 'Unexpected error occurred. Please try again.';

  @override
  String activityItemPieces(int count) {
    return '$count pcs';
  }

  @override
  String get stapleMilk => 'Milk';

  @override
  String get stapleBread => 'Bread';

  @override
  String get stapleEggs => 'Eggs';

  @override
  String get stapleCheese => 'Cheese';

  @override
  String get stapleApples => 'Apples';

  @override
  String get stapleBananas => 'Bananas';

  @override
  String get stapleChicken => 'Chicken breast';

  @override
  String get stapleTea => 'Black tea';

  @override
  String get stapleCoffee => 'Ground coffee';

  @override
  String get staplePasta => 'Pasta';

  @override
  String get profileUpdateFailed => 'Could not update profile. Try again.';

  @override
  String get familyUpdateFailed => 'Could not update family name. Try again.';

  @override
  String get socialProviderGoogle => 'Google';

  @override
  String get socialProviderApple => 'Apple';

  @override
  String get welcomeSkipButton => 'Skip';

  @override
  String get welcomeNextButton => 'Next';

  @override
  String get welcomeGetStartedButton => 'Get Started';

  @override
  String welcomeStepIndicator(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get welcomeSlide1Badge => 'FAMILY SYNC';

  @override
  String get welcomeSlide1Title =>
      'One shared grocery list for the whole family';

  @override
  String get welcomeSlide1Subtitle =>
      'Creating an account sets up your private family workspace. Invite loved ones to your family—your shopping list syncs instantly across all devices.';

  @override
  String get welcomeSlide1Feature1 =>
      'Instant real-time sync across family members';

  @override
  String get welcomeSlide1Feature2 =>
      'See who added each item and what is already bought';

  @override
  String get welcomeSlide2Badge => 'SMART CATALOGS';

  @override
  String get welcomeSlide2Title => 'Stores, tags, and barcodes in the cloud';

  @override
  String get welcomeSlide2Subtitle =>
      'Add items by voice or barcode scanner and sort them by store. Your account keeps your lists, custom stores, and tags backed up on any phone.';

  @override
  String get welcomeSlide2Feature1 =>
      'Voice input and barcode scanner (Walmart, Kroger & more)';

  @override
  String get welcomeSlide2Feature2 =>
      'Cloud backup for your custom stores, tags, and archive';

  @override
  String get welcomeSlide3Badge => 'FAMILY BUDGET';

  @override
  String get welcomeSlide3Title => 'Clear budget tracking and purchase history';

  @override
  String get welcomeSlide3Subtitle =>
      'Know your estimated checkout total before heading to the store, track monthly family spending limits, and view contribution insights.';

  @override
  String get welcomeSlide3Feature1 =>
      'Checkout estimates by store and monthly budget pacing';

  @override
  String get welcomeSlide3Feature2 =>
      'Clear spending analytics and family member contributions';

  @override
  String get onboardingItemSwipeRightTitle =>
      'Swipe right to mark as purchased';

  @override
  String get onboardingItemSwipeRightNote =>
      'The item will move to the Purchased section below';

  @override
  String get onboardingItemSwipeRightTag => 'Swipe →';

  @override
  String get onboardingItemSwipeLeftTitle => 'Swipe left to delete a card';

  @override
  String get onboardingItemSwipeLeftNote =>
      'You can undo deletion right after swiping';

  @override
  String get onboardingItemSwipeLeftTag => '← Swipe';

  @override
  String get onboardingItemTapDetailsTitle => 'Tap any card to edit details';

  @override
  String get onboardingItemTapDetailsNote =>
      'Set price, store, tag, note, or photo';

  @override
  String get onboardingItemTapDetailsTag => 'Details';

  @override
  String get onboardingItemAddBarTitle => 'Add items using the bottom bar';

  @override
  String get onboardingItemAddBarNote =>
      'Quick text input, barcode scanner, or voice';

  @override
  String get onboardingItemAddBarTag => 'Start';

  @override
  String get defaultTagUrgent => 'Urgent';

  @override
  String get defaultTagDairy => 'Dairy';

  @override
  String get defaultTagProduce => 'Produce';

  @override
  String get defaultTagBakery => 'Bakery';

  @override
  String get defaultTagHome => 'Home';

  @override
  String get defaultStoreWalmart => 'Walmart';

  @override
  String get defaultStoreKroger => 'Kroger';

  @override
  String get defaultStoreTarget => 'Target';

  @override
  String get defaultStoreCostco => 'Costco';

  @override
  String get defaultStoreAldi => 'Aldi';

  @override
  String get defaultStorePublix => 'Publix';

  @override
  String get defaultStoreSafeway => 'Safeway';

  @override
  String get defaultStoreMagnit => 'Magnit';

  @override
  String get defaultStoreLenta => 'Lenta';

  @override
  String get defaultStoreVkusVill => 'VkusVill';

  @override
  String get defaultStoreAuchan => 'Auchan';

  @override
  String get defaultStoreDixy => 'Dixy';

  @override
  String get defaultStoreOkey => 'O\'KEY';

  @override
  String get createListTabEmpty => 'Blank';

  @override
  String get createListTabRecipe => 'From recipe';

  @override
  String get recipeInputSectionLabel => 'RECIPE LINK OR TEXT';

  @override
  String get recipeInputHint =>
      'Paste a recipe link or copy-paste ingredient text…';

  @override
  String get recipePasteAction => 'Paste';

  @override
  String get recipeClearAction => 'Clear';

  @override
  String get recipeExtractButton => 'Extract ingredients';

  @override
  String get recipeReextractButton => 'Re-extract';

  @override
  String get recipeParsingStatus => 'Analyzing recipe…';

  @override
  String get recipeParsedBadgeAi => 'Parsed with AI';

  @override
  String get recipeParsedBadgeLocal => 'Parsed locally';

  @override
  String recipeIngredientsHeader(int selected, int total) {
    return 'INGREDIENTS ($selected of $total)';
  }

  @override
  String get recipeSelectAllAction => 'Select all';

  @override
  String get recipeDeselectAllAction => 'Deselect all';

  @override
  String recipeCreateWithCountButton(int count) {
    return 'Create list ($count)';
  }

  @override
  String get recipeAddCustomIngredientHint => 'Add an ingredient manually…';

  @override
  String get recipeInputEmptyError => 'Paste a recipe link or text';

  @override
  String get recipeNetworkError =>
      'Could not open this link. Copy the recipe text and paste it here.';

  @override
  String get recipeSiteBlockedError =>
      'This site blocks automatic loading — paste the recipe text';

  @override
  String get recipeNoIngredientsError =>
      'No ingredients found. Try pasting ingredients line by line.';

  @override
  String get recipeSelectAtLeastOneError => 'Select at least one ingredient';

  @override
  String get recipeDefaultListTitle => 'Recipe';

  @override
  String listCreatedWithItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'List created · $count items added',
      one: 'List created · $count item added',
    );
    return '$_temp0';
  }

  @override
  String get currencySettingTitle => 'Currency';

  @override
  String get currencySettingSubtitle => 'Prices and budget display';

  @override
  String get currencyPickerNote =>
      'Shared display symbol for the whole family without converting amounts';

  @override
  String get currencyUsdName => 'US Dollar';

  @override
  String get currencyEurName => 'Euro';

  @override
  String get currencyRubName => 'Russian Ruble';

  @override
  String get currencyGbpName => 'British Pound';

  @override
  String get currencyCnyName => 'Chinese Yuan';

  @override
  String get currencyJpyName => 'Japanese Yen';

  @override
  String get currencyChfName => 'Swiss Franc';

  @override
  String get currencyCadName => 'Canadian Dollar';

  @override
  String get invitePrivacyHiddenTitle => 'Invite hidden';

  @override
  String get switchFamilyDialogTitle => 'Switch family?';

  @override
  String switchFamilyMemberMessage(String code) {
    return 'Joining with code $code will remove you from your current family and switch you to the new one.';
  }

  @override
  String switchFamilySoleMemberMessage(String code) {
    return 'You are the only member of your current family. Joining with code $code will delete your current family and switch you to the new one.';
  }

  @override
  String get switchFamilyConfirm => 'Switch family';

  @override
  String get openSettingsAction => 'Open Settings';

  @override
  String get microphonePermissionDeniedError =>
      'Microphone access is disabled. Allow microphone and speech recognition in Settings, or type items below.';

  @override
  String get voiceRecognitionUnavailableError =>
      'Voice recognition is unavailable on this device. You can type items below.';

  @override
  String get cameraPermissionDeniedTitle => 'Camera access required';

  @override
  String get cameraPermissionDeniedBarcodeHint =>
      'Allow camera access in Settings, or enter the barcode manually below.';

  @override
  String get cameraPermissionDeniedQrHint =>
      'Allow camera access in Settings to scan a family invite QR code.';

  @override
  String get cameraUnavailableError => 'Camera is unavailable on this device.';

  @override
  String get photoPermissionDeniedError =>
      'Photo access is denied. Allow camera or photo library access in Settings.';

  @override
  String get createListFailed => 'Failed to create list';

  @override
  String get updateListFailed => 'Failed to update list';

  @override
  String get deleteListFailed => 'Failed to delete list';

  @override
  String get defaultUserFallback => 'User';

  @override
  String get storeNameTooLongError => 'Maximum 24 characters';

  @override
  String get unsavedChangesTitle => 'Discard changes?';

  @override
  String get unsavedChangesMessage =>
      'You have unsaved changes. Are you sure you want to leave without saving?';

  @override
  String get discardChangesButton => 'Discard';

  @override
  String get keepEditingButton => 'Keep editing';

  @override
  String get pushNotificationsDisabledTitle => 'Push notifications are off';

  @override
  String get pushNotificationsDeniedSubtitle =>
      'Allow notifications in device Settings to get updates when the app is closed.';

  @override
  String get pushNotificationsPromptSubtitle =>
      'Enable background alerts so you never miss family updates while shopping.';

  @override
  String get enablePushNotificationsButton => 'Enable';

  @override
  String get themeSettingTitle => 'Appearance';

  @override
  String get themeSettingSubtitle => 'Light, dark, or system theme';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeSystemDescription => 'Matches your device settings';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeLightDescription => 'Classic Notion light canvas';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get themeModeDarkDescription => 'Comfortable low-light palette';

  @override
  String get searchItemsTooltip => 'Search items';

  @override
  String get searchItemsHint => 'Search in list...';

  @override
  String get clearSearchTooltip => 'Clear search';

  @override
  String get clearSearchAction => 'Clear search';

  @override
  String get noSearchResultsTitle => 'Nothing found';

  @override
  String get noSearchResultsPrompt => 'Try a different query or clear search';

  @override
  String get frequentPurchasesSectionTitle => 'Buy again';

  @override
  String get frequentPurchasesSubtitle => 'Tap to add to this list';

  @override
  String frequentPurchaseAdded(String name) {
    return 'Added: $name';
  }

  @override
  String showMoreDaysAction(int count) {
    return 'Show more ($count)';
  }

  @override
  String get loadMoreButton => 'Load more';

  @override
  String get splashProfileLoadError =>
      'Could not load your profile. Check your connection and try again.';

  @override
  String get routeNotFoundTitle => 'Page not found';

  @override
  String get routeNotFoundMessage =>
      'This link is invalid or no longer available.';

  @override
  String get goHomeButton => 'Go to home';

  @override
  String get torchTooltip => 'Toggle flashlight';

  @override
  String get archivedListBanner => 'This list is archived';

  @override
  String get resetFiltersAction => 'Reset filters';

  @override
  String get settingsLoadError =>
      'Could not load profile settings. Check your connection and try again.';

  @override
  String get deleteAccountButton => 'Delete Account';

  @override
  String get deleteAccountDialogTitle => 'Delete Account?';

  @override
  String get deleteAccountDialogMessage =>
      'Your profile, settings, and account will be permanently deleted. If you are the only member of your family workspace, all its lists and data will also be removed. This action cannot be undone.';

  @override
  String get deleteAccountConfirmButton => 'Delete permanently';

  @override
  String get deleteAccountPasswordPrompt =>
      'Enter your password to confirm account deletion';

  @override
  String get deleteAccountPasswordHint => 'Current password';

  @override
  String get deleteAccountReauthButton => 'Continue & Delete';

  @override
  String get deleteAccountReauthCancelled =>
      'Verification was cancelled. Account was not deleted.';

  @override
  String get deleteAccountFailed =>
      'Could not delete account. Please try again.';

  @override
  String get deleteAccountSuccess => 'Your account has been deleted.';

  @override
  String get rotateInviteCodeButton => 'Reset code';

  @override
  String get rotateInviteCodeDialogTitle => 'Reset invite code?';

  @override
  String get rotateInviteCodeDialogMessage =>
      'The previous invite code and QR link will stop working immediately. Existing family members will stay in the workspace.';

  @override
  String get rotateInviteCodeConfirm => 'Generate new code';

  @override
  String rotateInviteCodeSuccess(String code) {
    return 'New invite code: $code';
  }

  @override
  String get rotateInviteCodeFailed =>
      'Could not reset invite code. Please try again.';

  @override
  String get currencyChangeBudgetDialogTitle => 'Change family currency?';

  @override
  String currencyChangeBudgetDialogMessage(String budget, String currency) {
    return 'Existing item prices and your monthly budget ($budget) will not be automatically converted to $currency. Would you like to reset the monthly budget or keep its current numeric value?';
  }

  @override
  String get currencyChangeResetBudgetAction => 'Reset budget & switch';

  @override
  String get currencyChangeKeepBudgetAction => 'Keep number & switch';

  @override
  String statsMixedCurrenciesNotice(String breakdown) {
    return 'Multiple currencies in period (not converted): $breakdown';
  }

  @override
  String get updateBudgetFailed =>
      'Could not save monthly budget. Please try again.';

  @override
  String get familyActionFailed =>
      'Could not complete family action. Please try again.';

  @override
  String get backButtonTooltip => 'Back';

  @override
  String get decreaseQuantityTooltip => 'Decrease quantity';

  @override
  String get increaseQuantityTooltip => 'Increase quantity';

  @override
  String get clearStoreTooltip => 'Clear store';

  @override
  String get clearTagTooltip => 'Clear tag';

  @override
  String get editListNameTooltip => 'Rename list';

  @override
  String get inviteQrCodeSemantics => 'Family invite QR code';

  @override
  String avatarOptionSemantics(int number) {
    return 'Avatar $number';
  }

  @override
  String tagColorOptionSemantics(int number) {
    return 'Color $number';
  }

  @override
  String get verificationCodeFieldLabel => '6-digit verification code';

  @override
  String get duplicateListAction => 'Duplicate list';

  @override
  String listCopyName(String name) {
    return '$name (copy)';
  }

  @override
  String listDuplicatedSuccess(String name) {
    return 'List duplicated: $name';
  }

  @override
  String get duplicateListFailed => 'Could not duplicate list';

  @override
  String get listActionsTooltip => 'List actions';

  @override
  String get exportChecklistAction => 'Export checklist';

  @override
  String get checklistCopiedSuccess => 'Checklist copied to clipboard';

  @override
  String get checklistEmptyExport => 'No items in this list yet';

  @override
  String get scanReceiptAction => 'Scan receipt (OCR)';

  @override
  String get receiptPickerTitle => 'Scan receipt';

  @override
  String get receiptPickerSubtitle =>
      'Take a photo or choose a receipt image to match items and fill prices';

  @override
  String get receiptFromCamera => 'Take photo';

  @override
  String get receiptFromGallery => 'Choose from gallery';

  @override
  String get receiptScanningStatus => 'Recognizing receipt...';

  @override
  String get receiptReviewTitle => 'Receipt items';

  @override
  String get receiptMatchedBadge => 'In list';

  @override
  String get receiptNewBadge => 'New';

  @override
  String receiptApplyButton(int count) {
    return 'Apply ($count)';
  }

  @override
  String receiptAppliedSuccess(int updated, int added) {
    return 'Updated $updated and added $added items from receipt';
  }

  @override
  String get receiptEmptyError => 'Could not recognize items on this receipt';

  @override
  String get receiptScanFailed =>
      'Receipt recognition failed. Try a clearer photo.';
}
