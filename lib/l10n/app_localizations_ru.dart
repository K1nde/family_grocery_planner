// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Sambag';

  @override
  String get welcomeTitle => 'Добро пожаловать!';

  @override
  String get welcomeSubtitle =>
      'Начните планировать покупки вместе с семьёй уже сегодня';

  @override
  String get emailTab => 'Email';

  @override
  String get phoneTab => 'Телефон';

  @override
  String get emailLabel => 'Email';

  @override
  String get phoneLabel => 'Телефон';

  @override
  String get emailHint => 'example@mail.ru';

  @override
  String get phoneHint => '+7 (999) 123-45-67';

  @override
  String get passwordLabel => 'Пароль';

  @override
  String get passwordHint => 'Минимум 6 символов';

  @override
  String get displayNameLabel => 'Имя (необязательно)';

  @override
  String get displayNameHint => 'Как к вам обращаться';

  @override
  String get showPasswordTooltip => 'Показать пароль';

  @override
  String get hidePasswordTooltip => 'Скрыть пароль';

  @override
  String get signInButton => 'Войти';

  @override
  String get signUpButton => 'Создать аккаунт';

  @override
  String get noAccountPrompt => 'Нет аккаунта? ';

  @override
  String get alreadyHaveAccountPrompt => 'Уже есть аккаунт? ';

  @override
  String get signUpLink => 'Зарегистрироваться';

  @override
  String get signInLink => 'Войти';

  @override
  String get orDivider => 'ИЛИ ЧЕРЕЗ';

  @override
  String get signInWithGoogle => 'Войти через Google';

  @override
  String get signInWithApple => 'Войти через Apple';

  @override
  String get appleAuthLater => 'Вход через Apple будет доступен позже';

  @override
  String get termsFooter =>
      'Продолжая, вы соглашаетесь с условиями использования и политикой конфиденциальности.';

  @override
  String get invitedBanner =>
      'Вас пригласили присоединиться к семье. Создайте аккаунт или войдите, чтобы продолжить.';

  @override
  String get enterValidEmail => 'Введите корректный email';

  @override
  String get enterValidPhone => 'Введите корректный номер телефона';

  @override
  String passwordMinLength(int min) {
    return 'Пароль должен содержать минимум $min символов';
  }

  @override
  String get noInternetError =>
      'Нет подключения к интернету. Попробуйте снова.';

  @override
  String get joinFamily => 'Присоединиться к семье';

  @override
  String get createFamily => 'Создать семью';

  @override
  String get inviteCode => 'Код приглашения';

  @override
  String get enterInviteCode => 'Введите код приглашения';

  @override
  String get inviteCodeHelper =>
      'Узнайте 6-значный код приглашения у члена вашей семьи.';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get settings => 'Настройки';

  @override
  String get language => 'Язык приложения';

  @override
  String get systemLanguage => 'Системный';

  @override
  String get systemLanguageDescription =>
      'Использовать язык системы устройства';

  @override
  String get russian => 'Русский';

  @override
  String get russianLanguageDescription => 'Русский язык интерфейса';

  @override
  String get english => 'English';

  @override
  String get englishLanguageDescription => 'English interface language';

  @override
  String get verifyEmailTitle => 'Подтверждение Email';

  @override
  String verifyEmailSubtitle(String email) {
    return 'Мы отправили 6-значный код подтверждения на адрес $email';
  }

  @override
  String get enterCodeLabel => 'Введите 6-значный код';

  @override
  String get verifyButton => 'Подтвердить и продолжить';

  @override
  String get resendCode => 'Отправить код повторно';

  @override
  String resendCodeIn(int seconds) {
    return 'Отправить повторно через $seconds сек';
  }

  @override
  String get changeEmail => 'Изменить email';

  @override
  String get invalidCodeError =>
      'Неверный код подтверждения. Пожалуйста, проверьте и попробуйте снова.';

  @override
  String get codeExpiredError => 'Срок действия кода истек. Запросите новый.';

  @override
  String get tooManyAttemptsError =>
      'Превышено количество попыток. Запросите новый код.';

  @override
  String get codeSentSuccess => 'Новый код отправлен на вашу почту.';

  @override
  String get pasteAction => 'Вставить';

  @override
  String get shoppingList => 'Список покупок';

  @override
  String get tabList => 'Список';

  @override
  String get tabStats => 'Статистика';

  @override
  String get tabProfile => 'Профиль';

  @override
  String get toBuySection => 'НУЖНО КУПИТЬ';

  @override
  String get purchasedSection => 'КУПЛЕНО';

  @override
  String get allPurchasedDone => 'Все запланированные товары куплены';

  @override
  String get emptyShoppingListTitle => 'Список покупок пуст';

  @override
  String get emptyShoppingListPrompt =>
      'Нажмите кнопку ниже, чтобы добавить первый товар.';

  @override
  String get noFilterResultsTitle => 'Нет товаров по фильтру';

  @override
  String get noFilterResultsPrompt =>
      'Попробуйте выбрать другие магазины в фильтре или сбросить его.';

  @override
  String get addItemButton => 'Добавить товар';

  @override
  String get editItemTitle => 'Редактировать товар';

  @override
  String get addItemTitle => 'Добавить товар';

  @override
  String get allStores => 'Все магазины';

  @override
  String get allStoresDescription => 'Показать товары из всех магазинов';

  @override
  String storeItemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count товаров',
      few: '$count товара',
      one: '$count товар',
      zero: 'Нет товаров',
    );
    return '$_temp0';
  }

  @override
  String get filter => 'Фильтр';

  @override
  String get filterStoresTooltip => 'Фильтр магазинов';

  @override
  String get filterByStore => 'Фильтр по магазинам';

  @override
  String get applyFilter => 'Применить';

  @override
  String get resetFilter => 'Сбросить';

  @override
  String get resetAll => 'Сбросить всё';

  @override
  String get resetAllTooltip => 'Сбросить все параметры';

  @override
  String get clearPurchased => 'Очистить';

  @override
  String get clearPurchasedTooltip => 'Очистить купленное';

  @override
  String get toBuyAction => 'В список';

  @override
  String get deleteAction => 'Удалить';

  @override
  String get deleteItemDialogTitle => 'Удалить товар?';

  @override
  String get deleteItemDialogMessage => 'будет удален из списка покупок.';

  @override
  String get itemAddedSuccess => 'Товар добавлен';

  @override
  String get itemUpdatedSuccess => 'Товар обновлен';

  @override
  String get itemDeletedSuccess => 'Товар удален';

  @override
  String get purchasedClearedSuccess => 'Купленные товары очищены';

  @override
  String get noPurchasedToClear => 'Нет купленных товаров для очистки';

  @override
  String get myFamily => 'Моя Семья';

  @override
  String get yourFamily => 'Ваша семья';

  @override
  String get invite => 'Пригласить';

  @override
  String get familyCreator => 'Создатель семьи';

  @override
  String get familyMember => 'Участник семьи';

  @override
  String get kickMemberDialogTitle => 'Исключить из семьи?';

  @override
  String kickMemberDialogMessage(String name) {
    return 'Вы действительно хотите исключить «$name» из семьи?';
  }

  @override
  String get kick => 'Исключить';

  @override
  String get memberKickedSuccess => 'Участник исключен из семьи';

  @override
  String get changeProfilePhoto => 'Изменить фото профиля';

  @override
  String get chooseFromGallery => 'Выбрать из галереи';

  @override
  String get orChooseAvatar => 'Или выберите аватар:';

  @override
  String get avatarUpdatedSuccess => 'Аватар успешно обновлен';

  @override
  String get avatarSelectedSuccess => 'Аватар выбран';

  @override
  String get signOutButton => 'Выйти из аккаунта';

  @override
  String get signOutDialogTitle => 'Выйти из аккаунта?';

  @override
  String get signOutDialogMessage =>
      'Вы уверены, что хотите выйти из своего аккаунта?';

  @override
  String get signOutConfirm => 'Выйти';

  @override
  String get signingOut => 'Выход из аккаунта...';

  @override
  String get noFamilyMembersYet => 'В семье пока нет других участников';

  @override
  String get youLabel => 'Вы';

  @override
  String get qtySuffix => 'шт.';

  @override
  String get inviteFamilyDialogTitle => 'Пригласить в семью';

  @override
  String inviteFamilyDialogMessage(String name) {
    return 'Отправьте этот код близким, чтобы они присоединились к семье «$name»:';
  }

  @override
  String get copyCodeButton => 'Скопировать';

  @override
  String get closeButton => 'Закрыть';

  @override
  String codeCopiedSuccess(String code) {
    return 'Код приглашения скопирован: $code';
  }

  @override
  String get budgetAndExpenses => 'Бюджет и расходы';

  @override
  String get monthExpenses => 'Траты в этом месяце';

  @override
  String currentMonthExpenses(String month) {
    return 'Траты за $month';
  }

  @override
  String get expenseDynamics => 'Динамика расходов';

  @override
  String get last6Months => 'За последние 6 месяцев';

  @override
  String get purchaseCategories => 'Категории покупок';

  @override
  String get categoriesSubtitle => 'За текущий месяц';

  @override
  String get purchaseHistory => 'История покупок';

  @override
  String get allEntries => 'Все записи';

  @override
  String get fullHistoryTitle => 'История покупок';

  @override
  String get today => 'Сегодня';

  @override
  String get yesterday => 'Вчера';

  @override
  String itemsCountShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count товаров',
      few: '$count товара',
      one: '$count товар',
    );
    return '$_temp0';
  }

  @override
  String get noPurchasesThisMonth => 'Нет покупок в этом месяце';

  @override
  String get noPurchaseHistory => 'История покупок пуста';

  @override
  String get noPurchaseHistoryPrompt =>
      'Купленные товары будут сохраняться здесь с датой и суммой.';

  @override
  String get categoryGroceries => 'Продукты';

  @override
  String get categoryBeverages => 'Напитки';

  @override
  String get categoryHousehold => 'Бытовая химия';

  @override
  String get categoryOther => 'Другое';

  @override
  String itemsPurchasedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count покупок',
      few: '$count покупки',
      one: '$count покупка',
    );
    return '$_temp0';
  }

  @override
  String get plannedSummary => 'Запланировано';

  @override
  String get purchasedSummary => 'Куплено';

  @override
  String get totalItems => 'Всего товаров';

  @override
  String get byStore => 'По магазинам';

  @override
  String get spent => 'Потрачено';

  @override
  String get notifications => 'Уведомления';

  @override
  String get notificationsSubtitle => 'Синхронизация и напоминания';

  @override
  String get subscriptionManagement => 'Управление подпиской';

  @override
  String get subscriptionSubtitle => 'Тариф Family Premium';

  @override
  String get supportBlock => 'Поддержка';

  @override
  String get helpAndFaq => 'Справка и FAQ';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get faqDescription =>
      'Здесь вы можете найти ответы на популярные вопросы по использованию приложения и совместным покупкам.';

  @override
  String get privacyPolicyDescription =>
      'Ваши данные надежно защищены. Мы не передаем вашу персональную информацию третьим лицам.';

  @override
  String get premiumFeatureComingSoon =>
      'Раздел управления премиум-подпиской будет доступен в следующем обновлении.';

  @override
  String get familySetupTitle => 'Ваша семья в Sambag';

  @override
  String get familySetupSubtitle =>
      'Придумайте название для семейного пространства — после этого вы сможете пригласить близких в семью.';

  @override
  String get familySetupJoinSubtitle =>
      'Введите 6-значный код приглашения от участника вашей семьи или отсканируйте QR-код.';

  @override
  String get createTab => 'Создать';

  @override
  String get joinTab => 'Присоединиться';

  @override
  String get familyNameLabel => 'Название семьи';

  @override
  String get familyNameHint => 'Например, Семья Ивановых';

  @override
  String get enterFamilyNameError => 'Введите название семьи';

  @override
  String get familyNameMinLengthError =>
      'Название должно содержать не менее 2 символов';

  @override
  String get inviteCodeLabel => 'Код приглашения';

  @override
  String get inviteCodeHint => 'Например, K4T9LZ';

  @override
  String get enterInviteCodeError => 'Введите код приглашения';

  @override
  String get inviteCodeLengthError => 'Код должен содержать 6 символов';

  @override
  String get createFamilyButton => 'Создать семью';

  @override
  String get joinFamilyButton => 'Присоединиться';

  @override
  String get storeLabel => 'Магазин';

  @override
  String get storeOther => 'Другой';

  @override
  String get itemNameLabel => 'Название товара';

  @override
  String get itemNameHint => 'Например, Молоко';

  @override
  String get enterItemNameError => 'Введите название товара';

  @override
  String get quantityLabel => 'Количество';

  @override
  String get enterQuantityError => 'Введите количество';

  @override
  String get quantityMinError => 'Количество должно быть не менее 1';

  @override
  String get priceLabel => 'Цена';

  @override
  String get priceOptionalLabel => 'Примерная цена (необязательно)';

  @override
  String get noteLabel => 'Заметка';

  @override
  String get noteOptionalLabel => 'Заметка (необязательно)';

  @override
  String get noteHint => 'Например, 2.5% жирности';

  @override
  String get saveChangesButton => 'Сохранить изменения';

  @override
  String get addToListButton => 'Добавить в список';

  @override
  String get updateStatusFailed => 'Не удалось обновить статус';

  @override
  String get addItemFailed => 'Не удалось добавить товар';

  @override
  String get updateItemFailed => 'Не удалось обновить товар';

  @override
  String get clearPurchasedFailed => 'Не удалось очистить товары';

  @override
  String get uploadImageFailed => 'Не удалось загрузить изображение';

  @override
  String get kickMemberFailed => 'Не удалось исключить участника';

  @override
  String get joinFamilyTitle => 'Присоединиться к семье';

  @override
  String get createFamilyTitle => 'Создать семью';

  @override
  String get inviteToFamilyTitle => 'Пригласить в семью';

  @override
  String get estimatedTotal => 'Примерный итог';

  @override
  String itemsWithoutPriceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count товаров без цены и не влияют на итог.',
      few: '$count товара без цены и не влияют на итог.',
      one: '$count товар без цены и не влияет на итог.',
    );
    return '$_temp0';
  }

  @override
  String storeStatsBreakdown(int pending, int purchased) {
    return '$pending запланировано • $purchased куплено';
  }

  @override
  String get statsLoadError => 'Не удалось загрузить статистику';

  @override
  String get retryButton => 'Повторить';

  @override
  String get somethingWentWrong => 'Что-то пошло не так';

  @override
  String get confirmLabel => 'Подтвердить';

  @override
  String get clearPurchasedDialogTitle => 'Очистить купленные товары?';

  @override
  String clearPurchasedDialogMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count купленных товаров будут удалены из списка.',
      few: '$count купленных товара будут удалены из списка.',
      one: '$count купленный товар будет удален из списка.',
    );
    return '$_temp0';
  }

  @override
  String get inputModeManual => 'Ручной';

  @override
  String get inputModeVoice => 'Голосом';

  @override
  String get inputModeScan => 'Сканер';

  @override
  String get voiceInputTitle => 'Голосовой ввод';

  @override
  String get voiceInputPrompt => 'Нажмите на микрофон и произнесите товар';

  @override
  String get voiceInputExample =>
      'Например: «Молоко 2 шт по 85 рублей в Волмарт, взять 3.2%»';

  @override
  String get voiceListening => 'Слушаю вас...';

  @override
  String get voiceTapToStop => 'Нажмите, чтобы остановить запись';

  @override
  String get voiceParsedSuccess => 'Товар успешно распознан!';

  @override
  String get voiceClear => 'Сбросить';

  @override
  String get scanBarcodePrompt => 'Наведите камеру на штрихкод товара';

  @override
  String get scanBarcodeSuccess => 'Товар найден в каталоге!';

  @override
  String get scanManualPrompt => 'Или введите штрихкод вручную:';

  @override
  String get scanManualAction => 'Найти товар';

  @override
  String get scanBarcodeNotFound => 'Штрихкод не найден в каталоге';

  @override
  String get scanBarcodeHint => 'Штрихкод (например, 4600123456789)';

  @override
  String get simulateScan => 'Тестовый штрихкод';

  @override
  String get storesSettings => 'Магазины';

  @override
  String get storesSettingsSubtitle => 'Настройка списка магазинов';

  @override
  String get standardStores => 'Стандартные сети';

  @override
  String get customStores => 'Мои магазины';

  @override
  String get addCustomStore => 'Добавить магазин';

  @override
  String get editCustomStore => 'Редактировать магазин';

  @override
  String get deleteCustomStore => 'Удалить магазин';

  @override
  String get storeNameLabel => 'Название магазина';

  @override
  String get storeNameHint => 'Например, ВкусВилл, Costco, Ашан';

  @override
  String get storeAlreadyExists => 'Такой магазин уже есть в списке';

  @override
  String deleteStoreConfirm(String name) {
    return 'Вы уверены, что хотите удалить магазин «$name»?';
  }

  @override
  String get noCustomStoresYet => 'Список магазинов пуст';

  @override
  String get addCustomStorePrompt =>
      'Добавьте магазины, которые вы посещаете, чтобы быстро выбирать их в карточке товара.';

  @override
  String get storeNameEmptyError => 'Введите название магазина';

  @override
  String get storeIconLabel => 'Иконка или логотип';

  @override
  String get chooseBuiltinIcon => 'Выбрать иконку';

  @override
  String get removeStorePhoto => 'Удалить фото';

  @override
  String get storePhotoAdded => 'Фото выбрано';

  @override
  String get notifyItemAdded => 'Добавление товара';

  @override
  String get notifyItemAddedSubtitle => 'Оповещения о новых товарах в списке';

  @override
  String get notifyItemDeleted => 'Удаление товаров';

  @override
  String get notifyItemDeletedSubtitle => 'Когда товары удаляются из списка';

  @override
  String get notifyItemEdited => 'Редактирование товара';

  @override
  String get notifyItemEditedSubtitle => 'Изменения названия, цены или заметок';

  @override
  String get notifyItemStatusChanged => 'Изменение статуса товара';

  @override
  String get notifyItemStatusChangedSubtitle =>
      'Отметки «Куплено» и «Нужно купить»';

  @override
  String get notifyUserJoinedFamily => 'Добавление пользователя в семью';

  @override
  String get notifyUserJoinedFamilySubtitle =>
      'Когда новый участник присоединяется';

  @override
  String get walmartDescription => 'Крупнейшая торговая сеть';

  @override
  String get krogerDescription => 'Сеть супермаркетов США';

  @override
  String get otherStoreDescription => 'Рынок или любой другой магазин';

  @override
  String get customStoreDescription => 'Пользовательский магазин';

  @override
  String get defaultStoreBadge => 'Базовый';

  @override
  String storeDeleted(String name) {
    return 'Магазин «$name» удален';
  }

  @override
  String storeUpdated(String name) {
    return 'Магазин «$name» обновлен';
  }

  @override
  String storeAdded(String name) {
    return 'Магазин «$name» добавлен';
  }

  @override
  String itemsAddedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавлено $count товаров',
      many: 'Добавлено $count товаров',
      few: 'Добавлено $count товара',
      one: 'Добавлен $count товар',
    );
    return '$_temp0';
  }

  @override
  String get itemPhotoModalTitle => 'Фотография товара';

  @override
  String get takePhoto => 'Сделать снимок';

  @override
  String get removePhoto => 'Удалить фото';

  @override
  String defaultItemNameBarcode(String code) {
    return 'Товар #$code';
  }

  @override
  String get confirmButton => 'Подтвердить';

  @override
  String get invalidEmailError => 'Введите корректный адрес эл. почты';

  @override
  String get emailAlreadyInUseError => 'Этот email уже зарегистрирован';

  @override
  String get weakPasswordError => 'Пароль должен содержать минимум 6 символов';

  @override
  String get wrongPasswordError => 'Неверный email или пароль';

  @override
  String get userNotFoundError => 'Аккаунт с таким email не найден';

  @override
  String get authFailed => 'Ошибка авторизации. Попробуйте еще раз.';

  @override
  String get tagLabel => 'Тег';

  @override
  String get noTagLabel => 'Без тега';

  @override
  String get noStoreLabel => 'Без магазина';

  @override
  String get filterNoStore => 'Без магазина';

  @override
  String get tagSelectionComingSoon => 'Выбор тегов скоро появится';

  @override
  String get frequentlyBoughtLabel => 'Часто покупаете';

  @override
  String get productNotFound => 'Указанного товара нет';

  @override
  String get barcodeSearchingBases =>
      'Поиск в базах Kroger, Walmart и Open Food Facts...';

  @override
  String get barcodeNotFoundDetails =>
      'Товар не найден в каталогах магазинов. Вы можете ввести данные вручную.';

  @override
  String get customSource => 'Свой товар';

  @override
  String itemsFoundCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Найдено $count товаров',
      few: 'Найдено $count товара',
      one: 'Найден $count товар',
    );
    return '$_temp0';
  }

  @override
  String get allWillBeAdded => 'Все будут добавлены';

  @override
  String addAllItemsButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавить все $count товаров',
      few: 'Добавить все $count товара',
      one: 'Добавить $count товар',
    );
    return '$_temp0';
  }

  @override
  String get shoppingListsTitle => 'Списки покупок';

  @override
  String get createListTitle => 'Новый список';

  @override
  String get listNameLabel => 'Название списка';

  @override
  String get listNameHint => 'Например: Продукты на неделю';

  @override
  String get listNameEmptyError => 'Введите название списка';

  @override
  String get listPreviewLabel => 'Превью списка';

  @override
  String get createListButton => 'Создать список';

  @override
  String get deleteListAction => 'Удалить список';

  @override
  String get renameListAction => 'Переименовать';

  @override
  String get deleteListConfirmTitle => 'Удалить список?';

  @override
  String get deleteListConfirmMessage =>
      'Все товары внутри этого списка также будут удалены.';

  @override
  String get emptyListsTitle => 'Списков пока нет';

  @override
  String get emptyListsPrompt =>
      'Нажмите кнопку внизу экрана, чтобы создать свой первый список покупок.';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count товаров',
      few: '$count товара',
      one: '$count товар',
    );
    return '$_temp0';
  }

  @override
  String get oldListName => 'old';

  @override
  String get listCreated => 'Список создан';

  @override
  String get listUpdated => 'Список обновлен';

  @override
  String get listDeleted => 'Список удален';

  @override
  String get saveAction => 'Сохранить';

  @override
  String get tagsSettings => 'Управление тегами';

  @override
  String get tagsSettingsSubtitle => 'Создание и редактирование тегов';

  @override
  String get noCustomTagsTitle => 'Нет созданных тегов';

  @override
  String get noCustomTagsSubtitle =>
      'Создавайте теги для удобной группировки товаров';

  @override
  String get addCustomTag => 'Добавить тег';

  @override
  String get editCustomTag => 'Редактировать тег';

  @override
  String get tagNameLabel => 'Название тега';

  @override
  String get tagNameHint => 'Например: Срочно';

  @override
  String get tagColorLabel => 'Цвет иконки';

  @override
  String get tagPreviewLabel => 'Превью тега';

  @override
  String get deleteCustomTag => 'Удалить тег';

  @override
  String deleteTagConfirm(String name) {
    return 'Вы уверены, что хотите удалить тег «$name»?';
  }

  @override
  String tagDeleted(String name) {
    return 'Тег «$name» удален';
  }

  @override
  String tagAdded(String name) {
    return 'Тег «$name» добавлен';
  }

  @override
  String tagUpdated(String name) {
    return 'Тег «$name» обновлен';
  }

  @override
  String get tagNameEmptyError => 'Введите название тега';

  @override
  String get tagNameTooLongError => 'Не более 20 символов';

  @override
  String get tagAlreadyExists => 'Тег с таким названием уже существует';

  @override
  String get selectTagTitle => 'Выберите тег';

  @override
  String get createNewTagAction => 'Создать новый тег';

  @override
  String get manageTagsAction => 'Управление тегами';

  @override
  String get filterItemsTitle => 'Фильтр товаров';

  @override
  String get filterTabStore => 'Магазин';

  @override
  String get filterTabAuthor => 'Автор';

  @override
  String get filterTabTag => 'Тег';

  @override
  String get allAuthors => 'Все авторы';

  @override
  String get allTags => 'Все теги';

  @override
  String get untagged => 'Без тега';

  @override
  String get addMoreItemsToggle => 'Создать ещё один товар';

  @override
  String get addMoreItemsSubtitle => 'Не закрывать форму после добавления';

  @override
  String get addAndContinueButton => 'Добавить и продолжить';

  @override
  String itemAddedContinuously(String name) {
    return '«$name» добавлен';
  }

  @override
  String get changeListIconAction => 'Изменить иконку';

  @override
  String listProgressBought(int purchased, int total) {
    return '$purchased из $total куплено';
  }

  @override
  String get listIconTitle => 'Иконка списка';

  @override
  String get newListPlaceholder => 'Новый список...';

  @override
  String get editListTitle => 'Редактировать список';

  @override
  String get editListAction => 'Редактировать';

  @override
  String get filterSectionStores => 'МАГАЗИНЫ';

  @override
  String get filterSectionTags => 'ТЕГИ';

  @override
  String get filterSectionAuthors => 'АВТОРЫ';

  @override
  String get filterResetAll => 'Сбросить все';

  @override
  String get filterResetSection => 'Сбросить';

  @override
  String get filterNoTag => 'Без категории';

  @override
  String filterCountLabel(int count) {
    return 'Фильтры: $count';
  }

  @override
  String get filterEmptyOptions => 'Нет доступных фильтров';

  @override
  String get allListsScope => 'Все списки';

  @override
  String get statsPeriodMonth => 'Этот месяц';

  @override
  String get statsPeriodPrevMonth => 'Прошлый месяц';

  @override
  String get statsPeriodWeek => 'Последние 7 дней';

  @override
  String get statsPeriodAllTime => 'За всё время';

  @override
  String get statsTotalSpentLabel => 'ПОТРАЧЕНО';

  @override
  String get statsPlannedLabel => 'В ПЛАНАХ';

  @override
  String get statsAvgItemPrice => 'СРЕДНИЙ ТОВАР';

  @override
  String get statsStoreBreakdown => 'Магазины';

  @override
  String get statsTagBreakdown => 'Категории и теги';

  @override
  String get statsNoDataForPeriod => 'Нет покупок за этот период';

  @override
  String get statsNoDataPrompt =>
      'Завершенные покупки появятся здесь с разбивкой по ценам.';

  @override
  String statsBoughtItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count куплено',
      many: '$count товаров куплено',
      few: '$count товара куплено',
      one: '$count товар куплен',
    );
    return '$_temp0';
  }

  @override
  String statsPlannedItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count в плане',
      many: '$count товаров в плане',
      few: '$count товара в плане',
      one: '$count товар в плане',
    );
    return '$_temp0';
  }

  @override
  String get statsBudgetTitle => 'Семейный бюджет';

  @override
  String get statsBudgetSetAction => 'Задать';

  @override
  String get statsBudgetEditAction => 'Изменить';

  @override
  String statsBudgetSpentOf(String spent, String budget) {
    return 'Потрачено $spent из $budget';
  }

  @override
  String statsBudgetSpentExceeded(String spent, String budget) {
    return 'Потрачено $spent при лимите $budget';
  }

  @override
  String statsBudgetRemaining(String remaining) {
    return 'Осталось $remaining';
  }

  @override
  String statsBudgetOver(String amount) {
    return 'Превышение на $amount';
  }

  @override
  String get statsBudgetDialogTitle => 'Бюджет на месяц';

  @override
  String get statsBudgetDialogHint => 'Лимит на месяц, например 500';

  @override
  String get statsBudgetDialogSave => 'Сохранить';

  @override
  String get statsBudgetDialogRemove => 'Сбросить бюджет';

  @override
  String statsBudgetPacingOnTrack(String projected) {
    return 'Темп в норме: прогноз $projected к концу месяца';
  }

  @override
  String statsBudgetPacingWarning(String projected) {
    return 'Превышение темпа: прогноз $projected к концу месяца';
  }

  @override
  String get statsBudgetNoBudgetPrompt =>
      'Установите лимит расходов для контроля темпа трат семьи';

  @override
  String get statsInsightsTitle => 'Инсайты и наблюдения';

  @override
  String statsTopItemsInsight(String items) {
    return 'Самые крупные покупки: $items';
  }

  @override
  String statsPlannedVsSpentInsight(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count позиций',
      many: '$count позиций',
      few: '$count позиции',
      one: '$count позиция',
    );
    return 'В планах еще $_temp0 на сумму $amount';
  }

  @override
  String statsAverageReceiptInsight(String amount) {
    return 'Средняя стоимость купленной позиции: $amount';
  }

  @override
  String get statsSavingsInsight =>
      'Покупки по списку помогают сохранять фокус и избегать спонтанных трат';

  @override
  String get statsFamilyContributionTitle => 'Вклад участников семьи';

  @override
  String statsFamilyContributionItems(int count) {
    return '$count поз.';
  }

  @override
  String get statsProBadge => 'Pro';

  @override
  String get statsProTeaserTitle => 'Family Grocery Intelligence';

  @override
  String get statsProTeaserSubtitle =>
      'Продвинутый финансовый контроль и оптимизация покупок';

  @override
  String get statsProTeaserAction => 'Возможности Pro';

  @override
  String get statsProFeatureExport => 'Экспорт отчетов в Excel, PDF и Notion';

  @override
  String get statsProFeatureAi => 'ИИ-прогноз регулярных покупок и экономии';

  @override
  String get statsProFeaturePriceCompare =>
      'Сравнение цен на корзину между магазинами';

  @override
  String get statsProModalTitle => 'Возможности подписки Pro';

  @override
  String get statsProModalClose => 'Закрыть';

  @override
  String get statsProModalComingSoon =>
      'Раздел находится в активной разработке. Скоро станет доступен!';

  @override
  String get settingsSectionAccount => 'МОЙ АККАУНТ';

  @override
  String get settingsSectionFamily => 'СЕМЕЙНОЕ ПРОСТРАНСТВО';

  @override
  String get settingsSectionCatalogs => 'СПРАВОЧНИКИ И ДАННЫЕ';

  @override
  String get settingsSectionPreferences => 'НАСТРОЙКИ ПРИЛОЖЕНИЯ';

  @override
  String get settingsSectionSupport => 'ПОМОЩЬ И АККАУНТ';

  @override
  String get changePhotoAction => 'Сменить фото';

  @override
  String get familyRenameAction => 'Переименовать';

  @override
  String get renameFamilyDialogTitle => 'Переименовать семью';

  @override
  String get renameFamilyDialogHint => 'Название семьи';

  @override
  String get renameFamilyDialogSave => 'Сохранить';

  @override
  String get familyRenamedSuccess => 'Название семьи обновлено';

  @override
  String familyInviteCodeChip(String code) {
    return 'Код: $code';
  }

  @override
  String get familyInviteCodeCopied => 'Код семьи скопирован';

  @override
  String customStoresCountBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count магазинов',
      many: '$count магазинов',
      few: '$count магазина',
      one: '$count магазин',
    );
    return '$_temp0';
  }

  @override
  String customTagsCountBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count тегов',
      many: '$count тегов',
      few: '$count тега',
      one: '$count тег',
    );
    return '$_temp0';
  }

  @override
  String get planBadgePro => 'PRO';

  @override
  String get planBadgeFree => 'Базовый';

  @override
  String appVersionLabel(String version) {
    return 'Версия $version';
  }

  @override
  String get settingsItemTagsSubtitle => 'Категории и цветовые метки';

  @override
  String get settingsItemLanguageSubtitle => 'Язык интерфейса';

  @override
  String get settingsItemProSubtitle => 'Экспорт отчетов и умные инсайты';

  @override
  String get groupingNoGroups => 'Без групп';

  @override
  String get groupingNoGrouping => 'Без группировки';

  @override
  String get groupingByTags => 'По тегам';

  @override
  String get groupingByStores => 'По магазинам';

  @override
  String get detailsTooltip => 'Детали';

  @override
  String get listsLoadError => 'Ошибка загрузки списков';

  @override
  String get itemsLoadError => 'Ошибка загрузки товаров';

  @override
  String get notificationFamilyMember => 'Член семьи';

  @override
  String notificationItemAdded(String author) {
    return '$author добавил(а) товар';
  }

  @override
  String notificationItemDeleted(String author) {
    return '$author удалил(а) товар';
  }

  @override
  String notificationItemEdited(String author) {
    return '$author изменил(а) товар';
  }

  @override
  String notificationItemPurchased(String author) {
    return '$author купил(а) товар';
  }

  @override
  String notificationItemRestored(String author) {
    return '$author вернул(а) товар в список';
  }

  @override
  String notificationUserJoined(String author) {
    return '$author присоединился(ась) к семье!';
  }

  @override
  String get todaySummaryTitle => 'Сводка на сегодня';

  @override
  String todayActiveLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count активных списков',
      many: '$count активных списков',
      few: '$count активных списка',
      one: '$count активный список',
    );
    return '$_temp0';
  }

  @override
  String todayToBuyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count к покупке',
      many: '$count к покупке',
      few: '$count к покупке',
      one: '$count к покупке',
    );
    return '$_temp0';
  }

  @override
  String get todaySummaryAllDone => 'Все покупки на сегодня завершены';

  @override
  String todayProgressText(int bought, int total) {
    return '$bought из $total куплено';
  }

  @override
  String get archiveAction => 'В архив';

  @override
  String get unarchiveAction => 'Восстановить';

  @override
  String get archiveAllAction => 'В архив все';

  @override
  String get archivedListsTitle => 'Архив списков';

  @override
  String archivedListsCount(int count) {
    return 'Архив ($count)';
  }

  @override
  String get archivedListsEmptyTitle => 'В архиве пусто';

  @override
  String get archivedListsEmptyPrompt =>
      'Здесь будут храниться завершённые списки';

  @override
  String listsArchivedSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count списков перемещено в архив',
      many: '$count списков перемещено в архив',
      few: '$count списка перемещены в архив',
      one: '$count список перемещён в архив',
    );
    return '$_temp0';
  }

  @override
  String get listArchivedSuccess => 'Список перемещён в архив';

  @override
  String get listRestoredSuccess => 'Список восстановлен из архива';

  @override
  String get undoAction => 'Отменить';

  @override
  String get deletePermanentlyAction => 'Удалить навсегда';

  @override
  String get deletePermanentlyConfirm =>
      'Удалить этот список навсегда? Это действие нельзя отменить.';

  @override
  String get archiveListAction => 'Архивировать список';

  @override
  String archivedOnDate(String date) {
    return 'В архиве с $date';
  }

  @override
  String get listTotalPrefix => 'Итого:';

  @override
  String get offlineSyncStatus => 'Нет сети · изменения сохранены';

  @override
  String get syncingStatus => 'Синхронизация изменений…';

  @override
  String get shareInviteLinkButton => 'Поделиться ссылкой';

  @override
  String shareInviteMessage(String familyName, String code, String link) {
    return 'Присоединяйтесь к нашей семье «$familyName» в Sambag!\n\nОткройте ссылку: $link\nИли введите код приглашения: $code';
  }

  @override
  String get scanQrToJoinHint => 'Наведите камеру, чтобы войти без ввода кода';

  @override
  String get scanQrInviteButton => 'Сканировать QR-код';

  @override
  String get scanQrInviteDialogTitle => 'Сканировать QR-код семьи';

  @override
  String get scanQrInviteDialogHint =>
      'Наведите камеру на QR-код на экране участника семьи';

  @override
  String get inviteViaLinkOrQr => 'Пригласить по ссылке или QR';

  @override
  String get inviteLinkCopiedSuccess => 'Ссылка-приглашение скопирована';

  @override
  String get invalidQrInviteError => 'QR-код не содержит приглашения в семью';

  @override
  String get leaveFamilyAction => 'Покинуть семью';

  @override
  String get leaveFamilyConfirmButton => 'Выйти';

  @override
  String get leaveFamilyDialogTitle => 'Покинуть семью?';

  @override
  String leaveFamilyDialogMessageMember(String familyName) {
    return 'Вы выйдете из семьи «$familyName». После этого вы сможете создать свою семью или войти в другую по ссылке или QR-коду.';
  }

  @override
  String leaveFamilyDialogMessageCreatorWithMembers(String familyName) {
    return 'Вы выйдете из семьи «$familyName», а права создателя автоматически перейдут другому участнику.';
  }

  @override
  String leaveFamilyDialogMessageCreatorAlone(String familyName) {
    return 'Вы единственный участник семьи «$familyName». При выходе она будет удалена, и вы сможете создать новую или войти в другую.';
  }

  @override
  String get forgotPasswordLink => 'Забыли пароль?';

  @override
  String get resetPasswordDialogTitle => 'Сброс пароля';

  @override
  String resetPasswordDialogMessage(String email) {
    return 'Мы отправим ссылку для сброса пароля на $email.';
  }

  @override
  String get resetPasswordSendButton => 'Отправить ссылку';

  @override
  String resetPasswordSent(String email) {
    return 'Письмо для сброса пароля отправлено на $email.';
  }

  @override
  String get familyAuthRequired => 'Необходимо войти в аккаунт.';

  @override
  String get familyCreateFailed =>
      'Не удалось создать семью. Попробуйте ещё раз.';

  @override
  String get familyJoinInvalidCode => 'Введите 6-значный код приглашения.';

  @override
  String get familyInviteNotFound =>
      'Код приглашения не найден. Проверьте код и попробуйте снова.';

  @override
  String get familyAlreadyMember => 'Вы уже состоите в этой семье.';

  @override
  String get familyJoinFailed =>
      'Не удалось присоединиться к семье. Попробуйте снова.';

  @override
  String get unexpectedError =>
      'Произошла непредвиденная ошибка. Попробуйте снова.';

  @override
  String activityItemPieces(int count) {
    return '$count шт.';
  }

  @override
  String get stapleMilk => 'Молоко';

  @override
  String get stapleBread => 'Хлеб';

  @override
  String get stapleEggs => 'Яйца';

  @override
  String get stapleCheese => 'Сыр';

  @override
  String get stapleApples => 'Яблоки';

  @override
  String get stapleBananas => 'Бананы';

  @override
  String get stapleChicken => 'Куриное филе';

  @override
  String get stapleTea => 'Чай чёрный';

  @override
  String get stapleCoffee => 'Кофе молотый';

  @override
  String get staplePasta => 'Макароны';

  @override
  String get profileUpdateFailed =>
      'Не удалось обновить профиль. Попробуйте снова.';

  @override
  String get familyUpdateFailed =>
      'Не удалось обновить название семьи. Попробуйте снова.';

  @override
  String get socialProviderGoogle => 'Google';

  @override
  String get socialProviderApple => 'Apple';

  @override
  String get welcomeSkipButton => 'Пропустить';

  @override
  String get welcomeNextButton => 'Далее';

  @override
  String get welcomeGetStartedButton => 'Начать';

  @override
  String welcomeStepIndicator(int current, int total) {
    return 'Шаг $current из $total';
  }

  @override
  String get welcomeSlide1Badge => 'СЕМЕЙНЫЙ ДОСТУП';

  @override
  String get welcomeSlide1Title => 'Один список покупок для всей семьи';

  @override
  String get welcomeSlide1Subtitle =>
      'Регистрация создаёт защищённое семейное пространство. Пригласите близких в семью — список покупок синхронизируется мгновенно на всех устройствах.';

  @override
  String get welcomeSlide1Feature1 =>
      'Мгновенная синхронизация между участниками семьи';

  @override
  String get welcomeSlide1Feature2 =>
      'Видно, кто добавил товар и что уже куплено';

  @override
  String get welcomeSlide2Badge => 'УМНЫЙ ПОРЯДОК';

  @override
  String get welcomeSlide2Title => 'Магазины, теги и штрихкоды в облаке';

  @override
  String get welcomeSlide2Subtitle =>
      'Добавляйте товары голосом или сканером и распределяйте их по магазинам. Аккаунт бережно сохранит ваши списки, свои магазины и теги на любом телефоне.';

  @override
  String get welcomeSlide2Feature1 =>
      'Голосовой ввод и сканер штрихкодов (Walmart, Kroger и др.)';

  @override
  String get welcomeSlide2Feature2 =>
      'Облачное хранение ваших магазинов, категорий и архива';

  @override
  String get welcomeSlide3Badge => 'СЕМЕЙНЫЙ БЮДЖЕТ';

  @override
  String get welcomeSlide3Title => 'Контроль расходов и история покупок';

  @override
  String get welcomeSlide3Subtitle =>
      'Узнавайте примерную сумму чека ещё до похода в магазин, следите за месячным лимитом семьи и смотрите статистику покупок по каждому участнику.';

  @override
  String get welcomeSlide3Feature1 =>
      'Расчёт чека по магазинам и контроль месячного бюджета';

  @override
  String get welcomeSlide3Feature2 =>
      'Наглядная статистика расходов и вклада участников семьи';

  @override
  String get onboardingItemSwipeRightTitle =>
      'Смахните вправо — отметить покупку';

  @override
  String get onboardingItemSwipeRightNote =>
      'Товар переместится в блок «Куплено» внизу списка';

  @override
  String get onboardingItemSwipeRightTag => 'Свайп →';

  @override
  String get onboardingItemSwipeLeftTitle =>
      'Смахните влево — удалить карточку';

  @override
  String get onboardingItemSwipeLeftNote =>
      'После удаления появится кнопка «Отменить»';

  @override
  String get onboardingItemSwipeLeftTag => '← Свайп';

  @override
  String get onboardingItemTapDetailsTitle => 'Нажмите на карточку для деталей';

  @override
  String get onboardingItemTapDetailsNote =>
      'Укажите цену, магазин, тег, заметку или фото';

  @override
  String get onboardingItemTapDetailsTag => 'Детали';

  @override
  String get onboardingItemAddBarTitle => 'Добавляйте товары строкой снизу';

  @override
  String get onboardingItemAddBarNote =>
      'Быстрый ввод текстом, сканер штрихкода и голос';

  @override
  String get onboardingItemAddBarTag => 'Старт';

  @override
  String get defaultTagUrgent => 'Срочно';

  @override
  String get defaultTagDairy => 'Молочка';

  @override
  String get defaultTagProduce => 'Овощи';

  @override
  String get defaultTagBakery => 'Выпечка';

  @override
  String get defaultTagHome => 'Дом';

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
  String get defaultStoreMagnit => 'Магнит';

  @override
  String get defaultStoreLenta => 'Лента';

  @override
  String get defaultStoreVkusVill => 'ВкусВилл';

  @override
  String get defaultStoreAuchan => 'Ашан';

  @override
  String get defaultStoreDixy => 'Дикси';

  @override
  String get defaultStoreOkey => 'ОКЕЙ';

  @override
  String get createListTabEmpty => 'Обычный';

  @override
  String get createListTabRecipe => 'Из рецепта';

  @override
  String get recipeInputSectionLabel => 'ССЫЛКА ИЛИ ТЕКСТ РЕЦЕПТА';

  @override
  String get recipeInputHint =>
      'Вставьте ссылку на рецепт или скопируйте текст со списком продуктов…';

  @override
  String get recipePasteAction => 'Вставить';

  @override
  String get recipeClearAction => 'Очистить';

  @override
  String get recipeExtractButton => 'Найти продукты';

  @override
  String get recipeReextractButton => 'Обновить список';

  @override
  String get recipeParsingStatus => 'Разбираем рецепт…';

  @override
  String get recipeParsedBadgeAi => 'Разобрано с AI';

  @override
  String get recipeParsedBadgeLocal => 'Разобрано локально';

  @override
  String recipeIngredientsHeader(int selected, int total) {
    return 'ПРОДУКТЫ ($selected из $total)';
  }

  @override
  String get recipeSelectAllAction => 'Выбрать все';

  @override
  String get recipeDeselectAllAction => 'Снять все';

  @override
  String recipeCreateWithCountButton(int count) {
    return 'Создать список ($count)';
  }

  @override
  String get recipeAddCustomIngredientHint => 'Добавить продукт вручную…';

  @override
  String get recipeInputEmptyError => 'Вставьте ссылку или текст рецепта';

  @override
  String get recipeNetworkError =>
      'Не удалось открыть ссылку. Скопируйте текст рецепта и вставьте его сюда.';

  @override
  String get recipeSiteBlockedError =>
      'Сайт запрещает автозагрузку — вставьте текст рецепта';

  @override
  String get recipeNoIngredientsError =>
      'Не удалось найти продукты. Попробуйте вставить список ингредиентов построчно.';

  @override
  String get recipeSelectAtLeastOneError => 'Выберите хотя бы один продукт';

  @override
  String get recipeDefaultListTitle => 'Рецепт';

  @override
  String listCreatedWithItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Список создан · добавлено $count товаров',
      many: 'Список создан · добавлено $count товаров',
      few: 'Список создан · добавлено $count товара',
      one: 'Список создан · добавлен $count товар',
    );
    return '$_temp0';
  }

  @override
  String get currencySettingTitle => 'Валюта';

  @override
  String get currencySettingSubtitle => 'Отображение цен и бюджета';

  @override
  String get currencyPickerNote =>
      'Общий знак отображения для всей семьи, без пересчёта сумм';

  @override
  String get currencyUsdName => 'Доллар США';

  @override
  String get currencyEurName => 'Евро';

  @override
  String get currencyRubName => 'Российский рубль';

  @override
  String get currencyGbpName => 'Фунт стерлингов';

  @override
  String get currencyCnyName => 'Китайский юань';

  @override
  String get currencyJpyName => 'Японская иена';

  @override
  String get currencyChfName => 'Швейцарский франк';

  @override
  String get currencyCadName => 'Канадский доллар';

  @override
  String get invitePrivacyHiddenTitle => 'Приглашение скрыто';

  @override
  String get switchFamilyDialogTitle => 'Сменить семью?';

  @override
  String switchFamilyMemberMessage(String code) {
    return 'Вступление по коду $code выведет вас из текущей семьи и переключит на новую.';
  }

  @override
  String switchFamilySoleMemberMessage(String code) {
    return 'Вы единственный участник текущей семьи. Вступление по коду $code удалит текущую семью и переключит вас на новую.';
  }

  @override
  String get switchFamilyConfirm => 'Сменить семью';

  @override
  String get openSettingsAction => 'Открыть настройки';

  @override
  String get microphonePermissionDeniedError =>
      'Нет доступа к микрофону. Разрешите микрофон и распознавание речи в настройках или введите товары текстом ниже.';

  @override
  String get voiceRecognitionUnavailableError =>
      'Голосовой ввод недоступен на этом устройстве. Вы можете ввести товары текстом ниже.';

  @override
  String get cameraPermissionDeniedTitle => 'Нужен доступ к камере';

  @override
  String get cameraPermissionDeniedBarcodeHint =>
      'Разрешите доступ к камере в настройках или введите штрихкод вручную ниже.';

  @override
  String get cameraPermissionDeniedQrHint =>
      'Разрешите доступ к камере в настройках, чтобы отсканировать QR-код приглашения.';

  @override
  String get cameraUnavailableError => 'Камера недоступна на этом устройстве.';

  @override
  String get photoPermissionDeniedError =>
      'Нет доступа к фото. Разрешите доступ к камере или галерее в настройках.';

  @override
  String get createListFailed => 'Не удалось создать список';

  @override
  String get updateListFailed => 'Не удалось обновить список';

  @override
  String get deleteListFailed => 'Не удалось удалить список';

  @override
  String get defaultUserFallback => 'Пользователь';

  @override
  String get storeNameTooLongError => 'Максимум 24 символа';

  @override
  String get unsavedChangesTitle => 'Несохранённые изменения';

  @override
  String get unsavedChangesMessage =>
      'У вас есть несохранённые изменения. Выйти без сохранения?';

  @override
  String get discardChangesButton => 'Выйти';

  @override
  String get keepEditingButton => 'Остаться';

  @override
  String get pushNotificationsDisabledTitle => 'Push-уведомления отключены';

  @override
  String get pushNotificationsDeniedSubtitle =>
      'Разрешите уведомления в настройках устройства, чтобы получать их в фоне.';

  @override
  String get pushNotificationsPromptSubtitle =>
      'Включите фоновые уведомления, чтобы не пропускать изменения списка в магазине.';

  @override
  String get enablePushNotificationsButton => 'Включить';

  @override
  String get themeSettingTitle => 'Оформление';

  @override
  String get themeSettingSubtitle => 'Светлая, тёмная или системная';

  @override
  String get themeModeSystem => 'Системная';

  @override
  String get themeModeSystemDescription => 'Как на устройстве';

  @override
  String get themeModeLight => 'Светлая';

  @override
  String get themeModeLightDescription => 'Светлая тема в стиле Notion';

  @override
  String get themeModeDark => 'Тёмная';

  @override
  String get themeModeDarkDescription => 'Комфортная тёмная палитра';

  @override
  String get searchItemsTooltip => 'Поиск товаров';

  @override
  String get searchItemsHint => 'Поиск по списку...';

  @override
  String get clearSearchTooltip => 'Очистить поиск';

  @override
  String get clearSearchAction => 'Сбросить поиск';

  @override
  String get noSearchResultsTitle => 'Ничего не найдено';

  @override
  String get noSearchResultsPrompt =>
      'Попробуйте другой запрос или сбросьте поиск';

  @override
  String get frequentPurchasesSectionTitle => 'Частые покупки';

  @override
  String get frequentPurchasesSubtitle => 'Нажмите, чтобы добавить в список';

  @override
  String frequentPurchaseAdded(String name) {
    return 'Добавлено: $name';
  }

  @override
  String showMoreDaysAction(int count) {
    return 'Показать ещё ($count)';
  }

  @override
  String get loadMoreButton => 'Загрузить ещё';

  @override
  String get splashProfileLoadError =>
      'Не удалось загрузить профиль. Проверьте подключение и попробуйте снова.';

  @override
  String get routeNotFoundTitle => 'Страница не найдена';

  @override
  String get routeNotFoundMessage =>
      'Эта ссылка недействительна или больше недоступна.';

  @override
  String get goHomeButton => 'На главную';

  @override
  String get torchTooltip => 'Включить фонарик';

  @override
  String get archivedListBanner => 'Этот список в архиве';

  @override
  String get resetFiltersAction => 'Сбросить фильтры';

  @override
  String get settingsLoadError =>
      'Не удалось загрузить настройки профиля. Проверьте подключение и попробуйте снова.';

  @override
  String get deleteAccountButton => 'Удалить аккаунт';

  @override
  String get deleteAccountDialogTitle => 'Удалить аккаунт?';

  @override
  String get deleteAccountDialogMessage =>
      'Ваш профиль, настройки и учётная запись будут удалены навсегда. Если вы единственный участник семьи, все её списки и данные также будут удалены. Это действие нельзя отменить.';

  @override
  String get deleteAccountConfirmButton => 'Удалить навсегда';

  @override
  String get deleteAccountPasswordPrompt =>
      'Введите пароль для подтверждения удаления аккаунта';

  @override
  String get deleteAccountPasswordHint => 'Текущий пароль';

  @override
  String get deleteAccountReauthButton => 'Подтвердить и удалить';

  @override
  String get deleteAccountReauthCancelled =>
      'Подтверждение отменено. Аккаунт не был удалён.';

  @override
  String get deleteAccountFailed =>
      'Не удалось удалить аккаунт. Попробуйте ещё раз.';

  @override
  String get deleteAccountSuccess => 'Ваш аккаунт удалён.';

  @override
  String get rotateInviteCodeButton => 'Обновить код';

  @override
  String get rotateInviteCodeDialogTitle => 'Обновить код приглашения?';

  @override
  String get rotateInviteCodeDialogMessage =>
      'Старый код приглашения и QR-ссылка сразу перестанут работать. Текущие участники останутся в семье.';

  @override
  String get rotateInviteCodeConfirm => 'Создать новый код';

  @override
  String rotateInviteCodeSuccess(String code) {
    return 'Новый код приглашения: $code';
  }

  @override
  String get rotateInviteCodeFailed =>
      'Не удалось обновить код приглашения. Попробуйте ещё раз.';

  @override
  String get currencyChangeBudgetDialogTitle => 'Сменить валюту семьи?';

  @override
  String currencyChangeBudgetDialogMessage(String budget, String currency) {
    return 'Цены товаров и текущий бюджет ($budget) не будут автоматически пересчитаны в $currency. Сбросить месячный бюджет или оставить текущее число?';
  }

  @override
  String get currencyChangeResetBudgetAction => 'Сбросить бюджет и сменить';

  @override
  String get currencyChangeKeepBudgetAction => 'Оставить число и сменить';

  @override
  String statsMixedCurrenciesNotice(String breakdown) {
    return 'Несколько валют за период (без конвертации): $breakdown';
  }

  @override
  String get updateBudgetFailed =>
      'Не удалось сохранить бюджет. Попробуйте ещё раз.';

  @override
  String get familyActionFailed =>
      'Не удалось выполнить действие. Попробуйте ещё раз.';

  @override
  String get backButtonTooltip => 'Назад';

  @override
  String get decreaseQuantityTooltip => 'Уменьшить количество';

  @override
  String get increaseQuantityTooltip => 'Увеличить количество';

  @override
  String get clearStoreTooltip => 'Сбросить магазин';

  @override
  String get clearTagTooltip => 'Сбросить тег';

  @override
  String get editListNameTooltip => 'Переименовать список';

  @override
  String get inviteQrCodeSemantics => 'QR-код приглашения в семью';

  @override
  String avatarOptionSemantics(int number) {
    return 'Аватар $number';
  }

  @override
  String tagColorOptionSemantics(int number) {
    return 'Цвет $number';
  }

  @override
  String get verificationCodeFieldLabel => '6-значный код подтверждения';

  @override
  String get duplicateListAction => 'Дублировать список';

  @override
  String listCopyName(String name) {
    return '$name (копия)';
  }

  @override
  String listDuplicatedSuccess(String name) {
    return 'Список продублирован: $name';
  }

  @override
  String get duplicateListFailed => 'Не удалось дублировать список';

  @override
  String get listActionsTooltip => 'Действия со списком';

  @override
  String get exportChecklistAction => 'Экспортировать чек-лист';

  @override
  String get checklistCopiedSuccess => 'Чек-лист скопирован в буфер обмена';

  @override
  String get checklistEmptyExport => 'В этом списке пока нет товаров';

  @override
  String get scanReceiptAction => 'Сканировать чек (OCR)';

  @override
  String get receiptPickerTitle => 'Сканировать чек';

  @override
  String get receiptPickerSubtitle =>
      'Сфотографируйте или выберите чек, чтобы отметить покупки и заполнить цены';

  @override
  String get receiptFromCamera => 'Сделать фото';

  @override
  String get receiptFromGallery => 'Выбрать из галереи';

  @override
  String get receiptScanningStatus => 'Распознаём чек...';

  @override
  String get receiptReviewTitle => 'Товары из чека';

  @override
  String get receiptMatchedBadge => 'В списке';

  @override
  String get receiptNewBadge => 'Новый';

  @override
  String receiptApplyButton(int count) {
    return 'Применить ($count)';
  }

  @override
  String receiptAppliedSuccess(int updated, int added) {
    return 'Обновлено: $updated, добавлено: $added из чека';
  }

  @override
  String get receiptEmptyError => 'Не удалось распознать товары на чеке';

  @override
  String get receiptScanFailed =>
      'Ошибка распознавания чека. Попробуйте более чёткое фото.';
}
