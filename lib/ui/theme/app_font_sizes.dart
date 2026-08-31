/// Централизованное управление размерами шрифтов приложения (масштаб 80%).
/// Чтобы изменить размер любого текстового элемента во всем приложении,
/// достаточно изменить значение в этом файле.
abstract class AppFontSizes {
  AppFontSizes._();

  /// 22.0 px (ранее 28.0) — Большие экраны приветствия и акцентные заголовки
  static const double display = 22.0;

  /// 21.0 px (ранее 26.0) — Заголовки авторизации
  static const double authTitle = 21.0;

  /// 18.0 px (ранее 22.0) — Заголовки экранов и имя пользователя в профиле
  static const double headline = 18.0;

  /// 16.0 px (ранее 20.0) — Крупные подзаголовки
  static const double titleLarge = 16.0;

  /// 14.5 px (ранее 18.0) — Стандартный размер заголовков AppBar и ключевых блоков
  static const double title = 14.5;

  /// 13.0 px (ранее 16.0) — Заголовки карточек и кнопки действий
  static const double titleMedium = 13.0;

  /// 12.0 px (ранее 15.0) — Выделенный текст элементов и инпутов
  static const double bodyLarge = 12.0;

  /// 11.0 px (ранее 14.0) — Основной текст приложения
  static const double body = 11.0;

  /// 10.5 px (ранее 13.0) — Вторичный текст и подсказки
  static const double bodySmall = 10.5;

  /// 10.0 px (ранее 12.0) — Лейблы, бейджи, кнопки навигации
  static const double label = 10.0;

  /// 9.0 px (ранее 11.0) — Мелкие подписи и второстепенные статусы
  static const double caption = 9.0;

  /// 8.0 px (ранее 10.0) — Микро-индикаторы и счетчики
  static const double badge = 8.0;
}
