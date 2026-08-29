// lib/core/config/smtp_config.dart

/// Конфигурация сервиса отправки писем
class SmtpConfig {
  SmtpConfig._();

  /// Ваш Google (Gmail) адрес
  static const String senderEmail = 'sastapov1@gmail.com';

  /// 16-значный пароль приложения Google (App Password)
  static const String appPassword = 'glos wtrg lsfh vnnf';

  /// Отображаемое имя отправителя
  static const String senderName = 'Family Grocery Planner';

  /// Бесплатный API-ключ Brevo (Sendinblue) — 300 бесплатных писем в день навсегда.
  /// Работает через защищенный HTTPS (порт 443) и никогда не блокируется провайдерами!
  /// Получить бесплатно за 1 минуту: https://app.brevo.com/settings/keys/api
  static const String brevoApiKey = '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';

  /// Бесплатный API-ключ Resend (https://resend.com) — 3000 писем в месяц.
  static const String resendApiKey = '';

  /// Проверка наличия хотя бы одного настроенного метода отправки
  static bool get isConfigured =>
      (senderEmail.isNotEmpty && appPassword.isNotEmpty) ||
      brevoApiKey.isNotEmpty ||
      resendApiKey.isNotEmpty;
}
