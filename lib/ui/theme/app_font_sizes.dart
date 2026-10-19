/// Централизованное управление размерами шрифтов приложения.
/// Основано на гармоничной типографической шкале Notion & Apple HIG.
abstract class AppFontSizes {
  AppFontSizes._();

  /// 24.0 px — Большие экраны приветствия и акцентные дисплейные заголовки
  static const double display = 24.0;

  /// 22.0 px — Заголовки экранов авторизации
  static const double authTitle = 22.0;

  /// 18.0 px — Заголовки экранов (AppBar) и имя пользователя в профиле
  static const double headline = 18.0;

  /// 16.0 px — Заголовки списков, карточек и крупные акценты
  static const double titleLarge = 16.0;

  /// 15.0 px — Названия товаров в карточках
  static const double title = 15.0;

  /// 14.0 px — Заголовки секций («К покупке», «Куплено»), кнопки действий
  static const double titleMedium = 14.0;

  /// 14.0 px — Выделенный текст элементов и инпутов
  static const double bodyLarge = 14.0;

  /// 14.0 px — Основной текст интерфейса и поля ввода
  static const double body = 14.0;

  /// 13.0 px — Суммы, цены, подытоги и вторичный текст
  static const double bodySmall = 13.0;

  /// 12.0 px — Чипы свойств (магазин, тег, количество), заметки, бейджи
  static const double label = 12.0;

  /// 11.0 px — Микро-подписи, даты и аватары
  static const double caption = 11.0;

  /// 10.0 px — Минимальный системный порог для микро-индикаторов
  static const double badge = 10.0;
}
