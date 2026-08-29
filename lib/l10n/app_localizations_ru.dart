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
  String get language => 'Language / Язык';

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
}
