/// Централизованное управление размерами шрифтов приложения.
/// Чтобы изменить размер любого текстового элемента во всем приложении,
/// достаточно изменить значение в этом файле.
abstract class AppFontSizes {
  AppFontSizes._();

  /// 28.0 px — Большие экраны приветствия и акцентные заголовки
  static const double display = 28.0;

  /// 26.0 px — Заголовки авторизации
  static const double authTitle = 26.0;

  /// 22.0 px — Заголовки экранов и имя пользователя в профиле
  static const double headline = 22.0;

  /// 20.0 px — Крупные подзаголовки
  static const double titleLarge = 20.0;

  /// 18.0 px — Стандартный размер заголовков AppBar и ключевых блоков
  static const double title = 18.0;

  /// 16.0 px — Заголовки карточек и кнопки действий
  static const double titleMedium = 16.0;

  /// 15.0 px — Выделенный текст элементов и инпутов
  static const double bodyLarge = 15.0;

  /// 14.0 px — Основной текст приложения
  static const double body = 14.0;

  /// 13.0 px — Вторичный текст и подсказки
  static const double bodySmall = 13.0;

  /// 12.0 px — Лейблы, бейджи, кнопки навигации
  static const double label = 12.0;

  /// 11.0 px — Мелкие подписи и второстепенные статусы
  static const double caption = 11.0;

  /// 10.0 px — Микро-индикаторы и счетчики
  static const double badge = 10.0;
}
