// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Семейные покупки';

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
  String get passwordHint => 'Минимум 8 символов';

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
  String get googleAuthLater => 'Вход через Google будет доступен позже';

  @override
  String get appleAuthLater => 'Вход через Apple будет доступен позже';

  @override
  String get termsFooter =>
      'НАЖИМАЯ «ВОЙТИ», ВЫ СОГЛАШАЕТЕСЬ С НАШИМИ УСЛОВИЯМИ ИСПОЛЬЗОВАНИЯ И ПОЛИТИКОЙ КОНФИДЕНЦИАЛЬНОСТИ';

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
  String get russian => 'Русский';

  @override
  String get english => 'English';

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
  String get allPurchasedDone => 'Все запланированные товары куплены! 🎉';

  @override
  String get emptyShoppingListTitle => 'Список покупок пуст';

  @override
  String get emptyShoppingListPrompt =>
      'Нажмите кнопку ниже, чтобы добавить первый товар.';

  @override
  String get addItemButton => 'Добавить товар';

  @override
  String get editItemTitle => 'Редактировать товар';

  @override
  String get addItemTitle => 'Добавить товар';

  @override
  String get allStores => 'Все магазины';

  @override
  String get filter => 'Фильтр';

  @override
  String get filterStoresTooltip => 'Фильтр магазинов';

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
}
