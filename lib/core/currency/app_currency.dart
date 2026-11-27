import '../../l10n/app_localizations.dart';

/// Поддерживаемые валюты приложения (8 самых популярных).
enum AppCurrency {
  usd(
    code: 'USD',
    symbol: r'$',
    symbolOnRight: false,
    spaceBetween: false,
    decimalDigits: 2,
    budgetPresets: [200, 500, 1000, 1500, 2000],
  ),
  eur(
    code: 'EUR',
    symbol: '€',
    symbolOnRight: false,
    spaceBetween: false,
    decimalDigits: 2,
    budgetPresets: [200, 500, 1000, 1500, 2000],
  ),
  rub(
    code: 'RUB',
    symbol: '₽',
    symbolOnRight: true,
    spaceBetween: true,
    decimalDigits: 2,
    budgetPresets: [15000, 30000, 50000, 75000, 100000],
  ),
  gbp(
    code: 'GBP',
    symbol: '£',
    symbolOnRight: false,
    spaceBetween: false,
    decimalDigits: 2,
    budgetPresets: [200, 500, 1000, 1500, 2000],
  ),
  cny(
    code: 'CNY',
    symbol: '¥',
    symbolOnRight: false,
    spaceBetween: false,
    decimalDigits: 2,
    budgetPresets: [1500, 3000, 5000, 8000, 10000],
  ),
  jpy(
    code: 'JPY',
    symbol: '¥',
    symbolOnRight: false,
    spaceBetween: false,
    decimalDigits: 0,
    budgetPresets: [30000, 50000, 80000, 100000, 150000],
  ),
  chf(
    code: 'CHF',
    symbol: 'CHF',
    symbolOnRight: false,
    spaceBetween: true,
    decimalDigits: 2,
    budgetPresets: [200, 500, 1000, 1500, 2000],
  ),
  cad(
    code: 'CAD',
    symbol: r'C$',
    symbolOnRight: false,
    spaceBetween: false,
    decimalDigits: 2,
    budgetPresets: [200, 500, 1000, 1500, 2000],
  );

  const AppCurrency({
    required this.code,
    required this.symbol,
    required this.symbolOnRight,
    required this.spaceBetween,
    required this.decimalDigits,
    required this.budgetPresets,
  });

  final String code;
  final String symbol;
  final bool symbolOnRight;
  final bool spaceBetween;
  final int decimalDigits;
  final List<int> budgetPresets;

  /// Короткий бейдж для строки настройки (например `$ USD`, `₽ RUB`, `CHF`).
  String get pillLabel => symbol == code ? code : '$symbol $code';

  /// Префикс для числового поля ввода цены/бюджета.
  String? get inputPrefixText => symbolOnRight ? null : '$symbol ';

  /// Суффикс для числового поля ввода цены/бюджета.
  String? get inputSuffixText => symbolOnRight ? ' $symbol' : null;

  /// Локализованное название валюты.
  String localizedName(AppLocalizations l10n) => switch (this) {
        AppCurrency.usd => l10n.currencyUsdName,
        AppCurrency.eur => l10n.currencyEurName,
        AppCurrency.rub => l10n.currencyRubName,
        AppCurrency.gbp => l10n.currencyGbpName,
        AppCurrency.cny => l10n.currencyCnyName,
        AppCurrency.jpy => l10n.currencyJpyName,
        AppCurrency.chf => l10n.currencyChfName,
        AppCurrency.cad => l10n.currencyCadName,
      };

  /// Поиск валюты по ISO-коду без учёта регистра (по умолчанию USD).
  static AppCurrency fromCode(String? code) {
    final normalized = code?.trim().toUpperCase();
    if (normalized == null || normalized.isEmpty) return AppCurrency.usd;
    for (final currency in AppCurrency.values) {
      if (currency.code == normalized) return currency;
    }
    return AppCurrency.usd;
  }
}
