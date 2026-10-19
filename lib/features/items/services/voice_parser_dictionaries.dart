/// Словари числительных, лемматизации и морфологические классификаторы для голосового парсера.
abstract final class VoiceParserDictionaries {
  // Словарь русских числительных
  static const Map<String, int> _ruUnits = {
    'ноль': 0,
    'один': 1,
    'одна': 1,
    'одно': 1,
    'одну': 1,
    'два': 2,
    'две': 2,
    'три': 3,
    'четыре': 4,
    'пять': 5,
    'шесть': 6,
    'семь': 7,
    'восемь': 8,
    'девять': 9,
  };

  static const Map<String, int> _ruTeens = {
    'десять': 10,
    'одиннадцать': 11,
    'двенадцать': 12,
    'тринадцать': 13,
    'четырнадцать': 14,
    'пятнадцать': 15,
    'шестнадцать': 16,
    'семнадцать': 17,
    'восемнадцать': 18,
    'девятнадцать': 19,
  };

  static const Map<String, int> _ruTens = {
    'двадцать': 20,
    'тридцать': 30,
    'сорок': 40,
    'пятьдесят': 50,
    'шестьдесят': 60,
    'семьдесят': 70,
    'восемьдесят': 80,
    'девяносто': 90,
  };

  static const Map<String, int> _ruHundreds = {
    'сто': 100,
    'двести': 200,
    'триста': 300,
    'четыреста': 400,
    'пятьсот': 500,
    'шестьсот': 600,
    'семьсот': 700,
    'восемьсот': 800,
    'девятьсот': 900,
  };

  static const Map<String, int> _ruSpecialQuantities = {
    'дюжина': 12,
    'дюжину': 12,
    'дюжины': 12,
    'десяток': 10,
    'десятка': 10,
    'десятков': 10,
    'пара': 2,
    'пару': 2,
    'пары': 2,
    'тройка': 3,
    'тройку': 3,
    'полтора': 2,
    'полторы': 2,
    'полкило': 1,
    'полкилограмма': 1,
    'пол-литра': 1,
    'поллитра': 1,
  };

  // Словарь английских числительных
  static const Map<String, int> _enUnits = {
    'zero': 0,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
  };

  static const Map<String, int> _enTeens = {
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'thirteen': 13,
    'fourteen': 14,
    'fifteen': 15,
    'sixteen': 16,
    'seventeen': 17,
    'eighteen': 18,
    'nineteen': 19,
  };

  static const Map<String, int> _enTens = {
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'fifty': 50,
    'sixty': 60,
    'seventy': 70,
    'eighty': 80,
    'ninety': 90,
  };

  static const Map<String, int> _enSpecialQuantities = {
    'dozen': 12,
    'dozens': 12,
    'couple': 2,
    'pair': 2,
    'half': 1,
  };

  // Словарь лемматизации популярных продуктов
  static const Map<String, String> _lemmatizationDictionary = {
    'молока': 'Молоко',
    'молоко': 'Молоко',
    'хлеба': 'Хлеб',
    'хлеб': 'Хлеб',
    'батона': 'Батон',
    'батон': 'Батон',
    'сыра': 'Сыр',
    'сыр': 'Сыр',
    'масла': 'Масло',
    'масло': 'Масло',
    'творога': 'Творог',
    'творог': 'Творог',
    'сметаны': 'Сметана',
    'сметану': 'Сметана',
    'сметана': 'Сметана',
    'кефира': 'Кефир',
    'кефир': 'Кефир',
    'яиц': 'Яйца',
    'яйца': 'Яйца',
    'яйцо': 'Яйца',
    'яблок': 'Яблоки',
    'яблоки': 'Яблоки',
    'яблока': 'Яблоки',
    'бананов': 'Бананы',
    'бананы': 'Бананы',
    'банан': 'Бананы',
    'помидоров': 'Помидоры',
    'помидоры': 'Помидоры',
    'томатов': 'Томаты',
    'томаты': 'Томаты',
    'огурцов': 'Огурцы',
    'огурцы': 'Огурцы',
    'огурец': 'Огурцы',
    'картошки': 'Картофель',
    'картофеля': 'Картофель',
    'картофель': 'Картофель',
    'моркови': 'Морковь',
    'морковки': 'Морковь',
    'морковь': 'Морковь',
    'лука': 'Лук',
    'лук': 'Лук',
    'чеснока': 'Чеснок',
    'чеснок': 'Чеснок',
    'капусты': 'Капуста',
    'капусту': 'Капуста',
    'капуста': 'Капуста',
    'курицы': 'Курица',
    'курицу': 'Курица',
    'курица': 'Курица',
    'говядины': 'Говядина',
    'говядину': 'Говядина',
    'говядина': 'Говядина',
    'свинины': 'Свинина',
    'свинину': 'Свинина',
    'свинина': 'Свинина',
    'фарша': 'Фарш',
    'фарш': 'Фарш',
    'рыбы': 'Рыба',
    'рыбу': 'Рыба',
    'рыба': 'Рыба',
    'колбасы': 'Колбаса',
    'колбасу': 'Колбаса',
    'колбаса': 'Колбаса',
    'сосисок': 'Сосиски',
    'сосиски': 'Сосиски',
    'чая': 'Чай',
    'чай': 'Чай',
    'кофе': 'Кофе',
    'воды': 'Вода',
    'воду': 'Вода',
    'вода': 'Вода',
    'сока': 'Сок',
    'сок': 'Сок',
    'сахара': 'Сахар',
    'сахар': 'Сахар',
    'соли': 'Соль',
    'соль': 'Соль',
    'муки': 'Мука',
    'муку': 'Мука',
    'мука': 'Мука',
    'макарон': 'Макароны',
    'макароны': 'Макароны',
    'риса': 'Рис',
    'рис': 'Рис',
    'гречки': 'Гречка',
    'гречку': 'Гречка',
    'гречка': 'Гречка',
    'овсянки': 'Овсянка',
    'печенья': 'Печенье',
    'печенье': 'Печенье',
    'шоколада': 'Шоколад',
    'шоколад': 'Шоколад',
    'конфет': 'Конфеты',
    'конфеты': 'Конфеты',
    'чипсов': 'Чипсы',
    'чипсы': 'Чипсы',
  };


  static final Set<String> _groceryProductHeadwords = {
    // Молочные продукты
    'молоко', 'молока', 'молоку', 'молоком',
    'кефир', 'кефира', 'кефиру', 'кефиром',
    'ряженка', 'ряженки', 'ряженку',
    'сметана', 'сметаны', 'сметану', 'сметаной',
    'творог', 'творога', 'творогу', 'творогом',
    'сыр', 'сыра', 'сыру', 'сыром', 'сыры',
    'брынза', 'брынзы', 'брынзу',
    'масло', 'масла', 'маслу', 'маслом',
    'сливки', 'сливок', 'сливкам',
    'йогурт', 'йогурта', 'йогурту', 'йогурты',
    'сырок', 'сырка', 'сырки',
    'сгущенка', 'сгущенки', 'сгущенку',
    'маргарин', 'маргарина',

    // Хлеб и выпечка
    'хлеб', 'хлеба', 'хлебу', 'хлебом',
    'батон', 'батона', 'батону', 'батоном',
    'булка', 'булки', 'булку', 'булок',
    'булочка', 'булочки', 'булочек',
    'багет', 'багета', 'багеты',
    'лаваш', 'лаваша', 'лаваши',
    'лепешка', 'лепешки', 'лепешку',
    'круассан', 'круассана', 'круассаны',
    'сухари', 'сухарей', 'сушки',

    // Мясо, птица, рыба, колбасы
    'мясо', 'мяса', 'мясу', 'мясом',
    'говядина', 'говядины', 'говядину',
    'свинина', 'свинины', 'свинину',
    'курица', 'курицы', 'курицу', 'курицей', 'цыпленок',
    'индейка', 'индейки', 'индейку',
    'фарш', 'фарша', 'фаршу', 'фаршем',
    'филе',
    'грудка', 'грудки', 'грудку',
    'окорочка', 'окорочок', 'бедра', 'крылья', 'крылышки',
    'рыба', 'рыбы', 'рыбу', 'рыбой',
    'лосось', 'лосося', 'форель', 'форели',
    'минтай', 'минтая', 'треска', 'трески', 'сельдь', 'селедка',
    'креветки', 'креветок', 'кальмары',
    'сосиски', 'сосисок', 'сардельки', 'сарделек',
    'колбаса', 'колбасы', 'колбасу', 'колбасой',
    'ветчина', 'ветчины', 'ветчину',
    'бекон', 'бекона',

    // Овощи и зелень
    'картошка', 'картошки', 'картошку',
    'картофель', 'картофеля', 'картофелю',
    'морковь', 'моркови', 'морковка', 'морковки', 'морковку',
    'лук', 'лука', 'луку', 'лучок',
    'чеснок', 'чеснока', 'чесноку',
    'капуста', 'капусты', 'капусту',
    'брокколи',
    'помидоры', 'помидоров', 'помидор',
    'томаты', 'томатов', 'томат',
    'огурцы', 'огурцов', 'огурец', 'огурца',
    'перец', 'перца', 'перцы',
    'кабачки', 'кабачков', 'кабачок',
    'баклажаны', 'баклажанов', 'баклажан',
    'свекла', 'свеклы', 'свеклу',
    'зелень', 'зелени',
    'укроп', 'укропа', 'петрушка', 'петрушки', 'петрушку',
    'салат', 'салата', 'шпинат', 'шпината', 'руккола',
    'грибы', 'грибов', 'шампиньоны', 'шампиньонов',

    // Фрукты и ягоды
    'яблоки', 'яблок', 'яблоко', 'яблока',
    'груши', 'груш', 'груша', 'грушу',
    'бананы', 'бананов', 'банан', 'банана',
    'апельсины', 'апельсинов', 'апельсин', 'апельсина',
    'мандарины', 'мандаринов', 'мандарин',
    'лимоны', 'лимонов', 'лимон',
    'виноград', 'винограда',
    'ягоды', 'ягод', 'клубника', 'клубники', 'клубнику',
    'малина', 'малины', 'малину',
    'черника', 'черники', 'черешня', 'черешни', 'вишня', 'вишни',
    'арбуз', 'арбуза', 'дыня', 'дыни', 'дыню',
    'авокадо', 'персики', 'персиков', 'персик',
    'абрикосы', 'абрикосов', 'манго', 'ананас', 'ананаса',

    // Бакалея и крупы
    'яйца', 'яиц', 'яйцо',
    'сахар', 'сахара', 'сахару', 'песок',
    'соль', 'соли',
    'мука', 'муки', 'муку',
    'макароны', 'макарон', 'спагетти', 'вермишель',
    'рис', 'риса', 'рису',
    'гречка', 'гречки', 'гречку', 'греча', 'гречи',
    'овсянка', 'овсянки', 'овсянку', 'хлопья', 'геркулес',
    'пшено', 'пшена', 'манка', 'манки',
    'горох', 'гороха', 'фасоль', 'фасоли', 'чечевица',
    'уксус', 'соус', 'соуса', 'кетчуп', 'кетчупа', 'майонез', 'майонеза',
    'паста', 'пасты', 'специи', 'приправа', 'приправы',

    // Напитки
    'вода', 'воды', 'воду', 'водой', 'минералка', 'минералки',
    'сок', 'сока', 'соку', 'соком', 'соки',
    'морс', 'морса', 'компот', 'компота',
    'газировка', 'газировки', 'кола', 'колы',
    'чай', 'чая', 'чаю', 'чаем',
    'кофе',
    'какао',

    // Сладости и снеки
    'печенье', 'печенья', 'пряники', 'пряников', 'вафли', 'вафель',
    'шоколад', 'шоколада', 'шоколадка', 'шоколадки',
    'конфеты', 'конфет', 'конфета', 'конфету',
    'торт', 'торта', 'пирожное', 'пирожные',
    'мармелад', 'мармелада', 'зефир', 'зефира',
    'чипсы', 'чипсов', 'сухарики', 'сухариков',
    'орехи', 'орехов', 'семечки', 'семечек',

    // Бытовые товары
    'мыло', 'мыла', 'шампунь', 'шампуня', 'гель', 'геля',
    'порошок', 'порошка', 'губки', 'губок',
    'салфетки', 'салфеток', 'бумага', 'бумаги', 'бумагу',
    'пакеты', 'пакетов',

    // English grocery headwords
    'milk', 'bread', 'butter', 'cheese', 'eggs', 'egg',
    'yogurt', 'cream', 'sugar', 'salt', 'flour', 'rice', 'pasta', 'spaghetti',
    'meat', 'beef', 'pork', 'chicken', 'turkey', 'fish', 'salmon', 'tuna',
    'sausages', 'bacon', 'ham',
    'apples', 'apple', 'bananas', 'banana', 'oranges', 'orange',
    'tomatoes', 'tomato', 'cucumbers', 'cucumber', 'potatoes', 'potato',
    'onions', 'onion', 'garlic', 'carrots', 'carrot', 'cabbage',
    'coffee', 'tea', 'water', 'juice', 'soda', 'coke',
    'cookies', 'cookie', 'chocolate', 'candy', 'candies', 'chips',
    'oil', 'sauce', 'ketchup', 'mayo', 'soap', 'shampoo', 'napkins',
  };

  static bool isGroceryProductHeadword(String word) {
    final w = cleanWord(word);
    if (w.isEmpty) return false;
    if (_groceryProductHeadwords.contains(w)) return true;
    if (_lemmatizationDictionary.containsKey(w)) return true;
    return false;
  }

  static bool isAdjectiveOrModifier(String word) {
    final w = cleanWord(word);
    if (w.isEmpty) return false;
    if (w == 'растительное' ||
        w == 'растительного' ||
        w == 'растительный' ||
        w == 'сливочное' ||
        w == 'сливочного' ||
        w == 'подсолнечное' ||
        w == 'подсолнечного' ||
        w == 'оливковое' ||
        w == 'оливкового' ||
        w == 'бородинский' ||
        w == 'бородинского' ||
        w == 'докторская' ||
        w == 'докторской' ||
        w == 'докторскую' ||
        w == 'российский' ||
        w == 'свежее' ||
        w == 'свежий' ||
        w == 'свежая' ||
        w == 'белый' ||
        w == 'белого' ||
        w == 'черный' ||
        w == 'черного' ||
        w == 'красный' ||
        w == 'красного' ||
        w == 'зеленый' ||
        w == 'зеленого' ||
        w == 'обезжиренное' ||
        w == 'обезжиренный' ||
        w == 'органическое' ||
        w == 'органический' ||
        w == 'fresh' ||
        w == 'organic' ||
        w == 'white' ||
        w == 'black' ||
        w == 'red' ||
        w == 'green') {
      return true;
    }

    if (w.endsWith('ное') ||
        w.endsWith('ного') ||
        w.endsWith('ному') ||
        w.endsWith('ным') ||
        w.endsWith('ная') ||
        w.endsWith('ной') ||
        w.endsWith('ную') ||
        w.endsWith('ный') ||
        w.endsWith('ные') ||
        w.endsWith('ных') ||
        w.endsWith('ским') ||
        w.endsWith('ское') ||
        w.endsWith('ского') ||
        w.endsWith('ская') ||
        w.endsWith('ской') ||
        w.endsWith('скую') ||
        w.endsWith('ский') ||
        w.endsWith('ские') ||
        w.endsWith('ских')) {
      return true;
    }

    return false;
  }

  static bool isQuantityOrNumberWord(String word) {
    final w = cleanWord(word);
    if (w.isEmpty) return false;
    if (RegExp(r'^\d+$').hasMatch(w)) return true;
    return resolveWordNumber(w) != null;
  }

  static bool isCurrencyOrPriceWord(String word) {
    final w = cleanWord(word);
    if (w.isEmpty) return false;
    return w.startsWith('руб') ||
        w == 'р' ||
        w == '₽' ||
        w.startsWith('коп') ||
        w == 'к' ||
        w.startsWith('доллар') ||
        w == 'usd' ||
        w == '\$' ||
        w == 'bucks' ||
        w == 'buck' ||
        w == 'dollar' ||
        w == 'dollars';
  }

  static bool isPriceIntroducer(String word) {
    final w = cleanWord(word);
    if (w.isEmpty) return false;
    return w == 'по' ||
        w == 'за' ||
        w == 'цена' ||
        w == 'стоимость' ||
        w == 'стоит' ||
        w == 'стоят' ||
        w == 'for' ||
        w == 'price' ||
        w == 'at';
  }

  static String cleanWord(String word) {
    return word.toLowerCase().replaceAll(
          RegExp(r'[^\p{L}\p{N}]', unicode: true),
          '',
        );
  }

  static int? resolveWordNumber(String word) {
    if (_ruUnits.containsKey(word)) return _ruUnits[word];
    if (_ruTeens.containsKey(word)) return _ruTeens[word];
    if (_ruTens.containsKey(word)) return _ruTens[word];
    if (_ruHundreds.containsKey(word)) return _ruHundreds[word];
    if (_ruSpecialQuantities.containsKey(word)) {
      return _ruSpecialQuantities[word];
    }
    if (_enUnits.containsKey(word)) return _enUnits[word];
    if (_enTeens.containsKey(word)) return _enTeens[word];
    if (_enTens.containsKey(word)) return _enTens[word];
    if (_enSpecialQuantities.containsKey(word)) {
      return _enSpecialQuantities[word];
    }
    return null;
  }

  static bool isUnitWord(String word) {
    final w = word.toLowerCase();
    return w.startsWith('шт') ||
        w.startsWith('пач') ||
        w.startsWith('упак') ||
        w.startsWith('бутыл') ||
        w.startsWith('бан') ||
        w.startsWith('короб') ||
        w.startsWith('булк') ||
        w.startsWith('бухан') ||
        w.startsWith('пакет') ||
        w.startsWith('кг') ||
        w.startsWith('кило') ||
        w.startsWith('гр') ||
        w.startsWith('грамм') ||
        w.startsWith('литр') ||
        w == 'л' ||
        w.startsWith('pack') ||
        w.startsWith('item') ||
        w.startsWith('bottle') ||
        w.startsWith('can') ||
        w.startsWith('box') ||
        w.startsWith('kg') ||
        w.startsWith('lb') ||
        w.startsWith('oz') ||
        w.startsWith('pcs');
  }

  static String normalizeUnit(String rawUnit) {
    final u = rawUnit.toLowerCase();
    if (u.startsWith('шт') ||
        u.startsWith('item') ||
        u.startsWith('pcs') ||
        u.startsWith('булк') ||
        u.startsWith('бухан')) {
      return 'шт';
    }
    if (u.startsWith('пач') || u.startsWith('упак') || u.startsWith('pack')) {
      return 'пач';
    }
    if (u.startsWith('кг') || u.startsWith('кило') || u.startsWith('kg')) {
      return 'кг';
    }
    if (u.startsWith('гр') || u.startsWith('грамм') || u.startsWith('g')) {
      return 'г';
    }
    if (u.startsWith('л') || u.startsWith('литр') || u.startsWith('liter')) {
      return 'л';
    }
    if (u.startsWith('бут') || u.startsWith('bottle')) {
      return 'бут';
    }
    if (u.startsWith('бан') || u.startsWith('can')) {
      return 'бан';
    }
    if (u.startsWith('короб') || u.startsWith('box')) {
      return 'кор';
    }
    return rawUnit;
  }

  static String applyLemmatization(String text) {
    final words = text.split(RegExp(r'\s+'));
    if (words.isEmpty) return text;

    final normalizedWords = <String>[];
    for (int i = 0; i < words.length; i++) {
      final w = words[i];
      final cleanW = cleanWord(w);
      if (_lemmatizationDictionary.containsKey(cleanW)) {
        final lemmatized = _lemmatizationDictionary[cleanW]!;
        normalizedWords.add(i == 0 ? lemmatized : lemmatized.toLowerCase());
      } else {
        normalizedWords.add(w);
      }
    }

    final result = normalizedWords.join(' ').trim();
    if (result.isEmpty) return text;
    return result[0].toUpperCase() + result.substring(1);
  }
}
