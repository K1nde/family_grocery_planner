import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'product_icon_resolver.dart';

class ProductItemPattern {
  const ProductItemPattern({
    required this.category,
    required this.icon,
    required this.keywords,
    this.color,
    this.backgroundColor,
  });

  final ProductCategory category;
  final FaIconData icon;
  final List<String> keywords;
  final Color? color;
  final Color? backgroundColor;
}

class ProductCategoryPattern {
  const ProductCategoryPattern({
    required this.category,
    required this.keywords,
  });

  final ProductCategory category;
  final List<String> keywords;
}

/// Точечные правила сопоставления для конкретных наименований товаров.
final List<ProductItemPattern> productItemPatterns = [
    // ----------------------------------------------------
    // 1. МОЛОЧНЫЕ ПРОДУКТЫ И ЯЙЦА (DAIRY & EGGS)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.dairy, icon: FaIconData(Icons.egg_rounded), color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['яйц', 'egg', 'eggs', 'яичн', 'перепелин', 'омлет'],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FaIconData(Icons.breakfast_dining_rounded), color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: ['масло сливочн', 'сливочное масло', 'butter'],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FaIconData(Icons.local_drink_rounded), color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['молок', 'milk', 'сливк', 'cream'],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FontAwesomeIcons.cheese, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: [ 'сыр', 'cheese', 'гауд', 'чеддер', 'пармезан', 'моцарелл', 'сулугуни', 'фета', 'брынз', 'сырок', 'маскарпоне', 'рикотта', 'gouda', 'cheddar', 'parmesan', 'mozzarella', 'feta', 'ricotta', ],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FaIconData(Icons.breakfast_dining_rounded), color: Color(0xFF2563EB), backgroundColor: Color(0xFFEFF6FF), keywords: ['творог', 'творож', 'cottage cheese'],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FontAwesomeIcons.jar, color: Color(0xFF3B82F6), backgroundColor: Color(0xFFEFF6FF), keywords: ['сметан', 'sour cream'],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FaIconData(Icons.blender_rounded), color: Color(0xFFEC4899), backgroundColor: Color(0xFFFDF2F8), keywords: ['йогурт', 'yogurt', 'yoghurt', 'активиа', 'danone'],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FaIconData(Icons.local_drink_rounded), color: Color(0xFF0D9488), backgroundColor: Color(0xFFF0FDFA), keywords: ['кефир', 'kefir', 'ряженк', 'айран', 'простокваш', 'тан'],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FontAwesomeIcons.jar, color: Color(0xFF2563EB), backgroundColor: Color(0xFFEFF6FF), keywords: ['сгущенк', 'сгущенн', 'condensed milk'],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FaIconData(Icons.eco_rounded), color: Color(0xFF16A34A), backgroundColor: Color(0xFFF0FDF4), keywords: [ 'овсяное молок', 'миндальное молок', 'кокосовое молок', 'соевое молок', 'немолоко', 'nemoloko', 'almond milk', 'oat milk', 'soy milk', 'coconut milk', ],),
    const ProductItemPattern(category: ProductCategory.dairy, icon: FontAwesomeIcons.cube, color: Color(0xFF78716C), backgroundColor: Color(0xFFF5F5F4), keywords: ['тофу', 'tofu'],),

    // ----------------------------------------------------
    // 2. ОВОЩИ, КОРНЕПЛОДЫ И ЗЕЛЕНЬ (VEGETABLES & GREENS)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.yard_rounded), color: Color(0xFF854D0E), backgroundColor: Color(0xFFFEFCE8), keywords: ['картоф', 'картош', 'potato', 'potatoes', 'драник'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FontAwesomeIcons.carrot, color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['морков', 'carrot', 'carrots'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.circle), color: Color(0xFFDC2626), backgroundColor: Color(0xFFFEF2F2), keywords: ['помидор', 'томат', 'tomato', 'tomatoes', 'черри'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.spa_rounded), color: Color(0xFF16A34A), backgroundColor: Color(0xFFF0FDF4), keywords: ['огурец', 'огурц', 'cucumber', 'cucumbers', 'корнишон'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.filter_vintage_rounded), color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['лук репчат', 'лук репк', 'лук красн', 'onion', 'onions', 'порей'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.flare_rounded), color: Color(0xFF78716C), backgroundColor: Color(0xFFF5F5F4), keywords: ['чеснок', 'garlic'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.eco_rounded), color: Color(0xFF15803D), backgroundColor: Color(0xFFF0FDF4), keywords: ['капуст', 'cabbage', 'пекинская'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.forest_rounded), color: Color(0xFF166534), backgroundColor: Color(0xFFF0FDF4), keywords: ['броккол', 'broccoli', 'цветная капуст', 'cauliflower'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.spa_rounded), color: Color(0xFF15803D), backgroundColor: Color(0xFFF0FDF4), keywords: ['кабачок', 'кабачк', 'цукини', 'zucchini'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.egg_rounded), color: Color(0xFF7E22CE), backgroundColor: Color(0xFFFAF5FF), keywords: ['баклажан', 'eggplant', 'aubergine'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FontAwesomeIcons.pepperHot, color: Color(0xFFDC2626), backgroundColor: Color(0xFFFEF2F2), keywords: ['перец болгар', 'перец сладк', 'bell pepper'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FontAwesomeIcons.pepperHot, color: Color(0xFFB91C1C), backgroundColor: Color(0xFFFEF2F2), keywords: ['чили', 'перец остр', 'перец горьк', 'chili', 'jalapeno', 'халапеньо'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.circle), color: Color(0xFF9D174D), backgroundColor: Color(0xFFFDF2F8), keywords: ['свекл', 'свёкл', 'beet', 'beetroot'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.circle), color: Color(0xFFBE185D), backgroundColor: Color(0xFFFDF2F8), keywords: ['редис', 'редьк', 'radish'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.eco_rounded), color: Color(0xFF16A34A), backgroundColor: Color(0xFFF0FDF4), keywords: ['салат листовой', 'айсберг', 'романо', 'латук', 'lettuce', 'руккол', 'arugula'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FontAwesomeIcons.leaf, color: Color(0xFF15803D), backgroundColor: Color(0xFFF0FDF4), keywords: [ 'укроп', 'петрушк', 'кинза', 'базилик', 'зелень', 'шпинат', 'dill', 'parsley', 'cilantro', 'spinach', 'basil', ],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.grass_rounded), color: Color(0xFF16A34A), backgroundColor: Color(0xFFF0FDF4), keywords: ['сельдерей', 'celery'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.egg_rounded), color: Color(0xFF4D7C0F), backgroundColor: Color(0xFFF7FEE7), keywords: ['авокадо', 'avocado'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.circle), color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['тыкв', 'pumpkin', 'squash'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.grain_rounded), color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['кукуруз', 'corn'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.forest_rounded), color: Color(0xFF78716C), backgroundColor: Color(0xFFF5F5F4), keywords: ['гриб', 'шампиньон', 'вешенк', 'mushroom', 'mushrooms', 'белые гриб'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.yard_rounded), color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['имбир', 'ginger'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.grass_rounded), color: Color(0xFF16A34A), backgroundColor: Color(0xFFF0FDF4), keywords: ['спарж', 'asparagus'],),
    const ProductItemPattern(category: ProductCategory.vegetables, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFF15803D), backgroundColor: Color(0xFFF0FDF4), keywords: ['горошек свеж', 'стручковый горох', 'зеленый горошек'],),

    // ----------------------------------------------------
    // 3. ФРУКТЫ И ЯГОДЫ (FRUITS & BERRIES)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.appleWhole, color: Color(0xFFDC2626), backgroundColor: Color(0xFFFEF2F2), keywords: ['яблок', 'apple', 'apples'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.lemon, color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['банан', 'banana', 'bananas'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.lemon, color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['апельсин', 'orange', 'oranges'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.lemon, color: Color(0xFFF97316), backgroundColor: Color(0xFFFFF7ED), keywords: ['мандарин', 'клементин', 'mandarin', 'tangerine'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.lemon, color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: ['лимон', 'лайм', 'lemon', 'lime'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.appleWhole, color: Color(0xFF65A30D), backgroundColor: Color(0xFFF7FEE7), keywords: ['груш', 'pear', 'pears'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFF7C3AED), backgroundColor: Color(0xFFFAF5FF), keywords: ['виноград', 'кишмиш', 'grape', 'grapes'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFFE11D48), backgroundColor: Color(0xFFFFF1F2), keywords: ['клубник', 'земляник', 'strawberry'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFFBE185D), backgroundColor: Color(0xFFFDF2F8), keywords: ['малин', 'raspberry'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFF2563EB), backgroundColor: Color(0xFFEFF6FF), keywords: ['голубик', 'черник', 'blueberry'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFF991B1B), backgroundColor: Color(0xFFFEF2F2), keywords: ['вишн', 'черешн', 'cherry', 'cherries'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.pizzaSlice, color: Color(0xFFE11D48), backgroundColor: Color(0xFFFFF1F2), keywords: ['арбуз', 'watermelon'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.lemon, color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: ['дын', 'melon'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.appleWhole, color: Color(0xFFF97316), backgroundColor: Color(0xFFFFF7ED), keywords: ['персик', 'нектарин', 'peach', 'nectarine'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.appleWhole, color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['абрикос', 'apricot'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.appleWhole, color: Color(0xFF6B21A8), backgroundColor: Color(0xFFFAF5FF), keywords: ['слив', 'plum'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FaIconData(Icons.filter_vintage_rounded), color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['ананас', 'pineapple'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.appleWhole, color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['манго', 'mango'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FaIconData(Icons.circle), color: Color(0xFF65A30D), backgroundColor: Color(0xFFF7FEE7), keywords: ['киви', 'kiwi'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FaIconData(Icons.circle), color: Color(0xFF991B1B), backgroundColor: Color(0xFFFEF2F2), keywords: ['гранат', 'pomegranate'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.appleWhole, color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['хурм', 'persimmon'],),
    const ProductItemPattern(category: ProductCategory.fruits, icon: FontAwesomeIcons.leaf, color: Color(0xFF78350F), backgroundColor: Color(0xFFFEF3C7), keywords: ['изюм', 'кураг', 'чернослив', 'сухофрукт', 'финик', 'raisin', 'dates'],),

    // ----------------------------------------------------
    // 4. МЯСО И ПТИЦА (MEAT & POULTRY)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.drumstickBite, color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: [ 'куриц', 'курин', 'цыпленок', 'chicken', 'окороч', 'бедро курин', 'голень курин', 'филе курин', 'грудк', 'крылышк', ],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.drumstickBite, color: Color(0xFFC2410C), backgroundColor: Color(0xFFFFF7ED), keywords: ['индейк', 'индоутк', 'turkey'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.cow, color: Color(0xFF991B1B), backgroundColor: Color(0xFFFEF2F2), keywords: ['говядин', 'телятин', 'beef', 'veal'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FaIconData(Icons.dinner_dining_rounded), color: Color(0xFFB91C1C), backgroundColor: Color(0xFFFEF2F2), keywords: ['стейк', 'steak', 'рибай', 'стриплойн', 'тибон'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.bacon, color: Color(0xFFDC2626), backgroundColor: Color(0xFFFEF2F2), keywords: ['свинин', 'pork', 'свиная'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.bone, color: Color(0xFF7F1D1D), backgroundColor: Color(0xFFFEF2F2), keywords: ['баранин', 'ягнятин', 'lamb'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FaIconData(Icons.restaurant_rounded), color: Color(0xFFB91C1C), backgroundColor: Color(0xFFFEF2F2), keywords: ['фарш', 'mince', 'minced'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.hotdog, color: Color(0xFFE11D48), backgroundColor: Color(0xFFFFF1F2), keywords: ['сосиск', 'сардельк', 'sausage', 'sausages', 'wieners'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.hotdog, color: Color(0xFFBE123C), backgroundColor: Color(0xFFFFF1F2), keywords: ['колбас', 'докторская', 'салями', 'salami', 'сервелат'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.bacon, color: Color(0xFFE11D48), backgroundColor: Color(0xFFFFF1F2), keywords: ['ветчин', 'ham', 'прошутто', 'хамон'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.bacon, color: Color(0xFFBE123C), backgroundColor: Color(0xFFFFF1F2), keywords: ['бекон', 'bacon', 'грудинк'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.burger, color: Color(0xFF854D0E), backgroundColor: Color(0xFFFEFCE8), keywords: ['котлет', 'биточки', 'тефтел', 'фрикадельк', 'meatballs'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FaIconData(Icons.outdoor_grill_rounded), color: Color(0xFFB91C1C), backgroundColor: Color(0xFFFEF2F2), keywords: ['шашлык', 'bbq', 'люля-кебаб'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.jar, color: Color(0xFF92400E), backgroundColor: Color(0xFFFEF3C7), keywords: ['паштет', 'pate'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.bone, color: Color(0xFF7F1D1D), backgroundColor: Color(0xFFFEF2F2), keywords: ['печень', 'печенка', 'liver', 'субпродукт'],),
    const ProductItemPattern(category: ProductCategory.meat, icon: FontAwesomeIcons.drumstickBite, color: Color(0xFF9A3412), backgroundColor: Color(0xFFFFF7ED), keywords: ['утк', 'гусь', 'duck'],),

    // ----------------------------------------------------
    // 5. РЫБА И МОРЕПРОДУКТЫ (FISH & SEAFOOD)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.fish, icon: FaIconData(Icons.set_meal_rounded), color: Color(0xFFE11D48), backgroundColor: Color(0xFFFFF1F2), keywords: ['лосос', 'salmon', 'форел', 'trout', 'семг', 'горбуш'],),
    const ProductItemPattern(category: ProductCategory.fish, icon: FontAwesomeIcons.fish, color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: [ 'рыб', 'fish', 'треск', 'минтай', 'хек', 'cod', 'судак', 'окунь', 'камбал', 'сибас', 'дорад', 'сельдь', 'селедк', 'herring', 'скумбри', 'mackerel', ],),
    const ProductItemPattern(category: ProductCategory.fish, icon: FontAwesomeIcons.fish, color: Color(0xFF0369A1), backgroundColor: Color(0xFFF0F9FF), keywords: ['тунец', 'tuna'],),
    const ProductItemPattern(category: ProductCategory.fish, icon: FontAwesomeIcons.shrimp, color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['креветк', 'shrimp', 'prawn', 'лангустин'],),
    const ProductItemPattern(category: ProductCategory.fish, icon: FontAwesomeIcons.fishFins, color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['кальмар', 'squid', 'осьминог', 'octopus'],),
    const ProductItemPattern(category: ProductCategory.fish, icon: FontAwesomeIcons.fishFins, color: Color(0xFF0F766E), backgroundColor: Color(0xFFF0FDFA), keywords: ['миди', 'mussel', 'устриц', 'oyster'],),
    const ProductItemPattern(category: ProductCategory.fish, icon: FontAwesomeIcons.shrimp, color: Color(0xFFDC2626), backgroundColor: Color(0xFFFEF2F2), keywords: ['краб', 'crab', 'крабовые палочк'],),
    const ProductItemPattern(category: ProductCategory.fish, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFFB91C1C), backgroundColor: Color(0xFFFEF2F2), keywords: ['икра', 'caviar'],),
    const ProductItemPattern(category: ProductCategory.fish, icon: FontAwesomeIcons.shrimp, color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['морепродукт', 'seafood'],),
    const ProductItemPattern(category: ProductCategory.fish, icon: FontAwesomeIcons.fishFins, color: Color(0xFF475569), backgroundColor: Color(0xFFF1F5F9), keywords: ['шпрот', 'сардин', 'кильк', 'сайр', 'рыбные консерв'],),

    // ----------------------------------------------------
    // 6. ХЛЕБ И ВЫПЕЧКА (BAKERY)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.bakery, icon: FontAwesomeIcons.breadSlice, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['хлеб бел', 'батон', 'булк', 'белый хлеб', 'white bread'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FontAwesomeIcons.breadSlice, color: Color(0xFF78350F), backgroundColor: Color(0xFFFEF3C7), keywords: ['хлеб черн', 'ржаной', 'бородинск', 'черный хлеб', 'rye bread'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FontAwesomeIcons.breadSlice, color: Color(0xFFB45309), backgroundColor: Color(0xFFFFFBEB), keywords: ['багет', 'baguette'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FaIconData(Icons.bakery_dining_rounded), color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['круассан', 'croissant'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FaIconData(Icons.bakery_dining_rounded), color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['чиабатт', 'фокачч', 'ciabatta'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FontAwesomeIcons.breadSlice, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['лаваш', 'пита', 'pita', 'лепешк', 'тортиль'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FontAwesomeIcons.burger, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['булочки для бургер', 'булочка'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FontAwesomeIcons.breadSlice, color: Color(0xFFB45309), backgroundColor: Color(0xFFFFFBEB), keywords: ['тост', 'toast'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FaIconData(Icons.radio_button_unchecked_rounded), color: Color(0xFFB45309), backgroundColor: Color(0xFFFFFBEB), keywords: ['сухар', 'сушк', 'баранк', 'бублик'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FaIconData(Icons.bakery_dining_rounded), color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['слойк', 'пирожок', 'пирожк', 'самс', 'хачапур'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FaIconData(Icons.radio_button_unchecked_rounded), color: Color(0xFFBE185D), backgroundColor: Color(0xFFFDF2F8), keywords: ['пончик', 'донат', 'donut', 'donuts'],),
    const ProductItemPattern(category: ProductCategory.bakery, icon: FontAwesomeIcons.plateWheat, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['блин', 'блинчик', 'оладь', 'pancake'],),

    // ----------------------------------------------------
    // 7. БАКАЛЕЯ И КРУПЫ (GROCERY & GRAINS)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.grocery, icon: FaIconData(Icons.ramen_dining_rounded), color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: [ 'макарон', 'паста', 'pasta', 'спагетти', 'spaghetti', 'рожк', 'вермишель', 'пенне', 'фузилли', 'лапш', ],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FontAwesomeIcons.bowlRice, color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['рис', 'rice', 'басмати', 'жасмин', 'плов'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FaIconData(Icons.grain_rounded), color: Color(0xFF854D0E), backgroundColor: Color(0xFFFEFCE8), keywords: ['гречк', 'гречнев', 'buckwheat'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FaIconData(Icons.grain_rounded), color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['овсянк', 'геркулес', 'oats', 'oatmeal'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FontAwesomeIcons.wheatAwn, color: Color(0xFFB45309), backgroundColor: Color(0xFFFFFBEB), keywords: ['мук', 'flour'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FontAwesomeIcons.cubes, color: Color(0xFF0D9488), backgroundColor: Color(0xFFF0FDFA), keywords: ['сахар', 'sugar', 'рафинад'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FaIconData(Icons.scatter_plot_rounded), color: Color(0xFF64748B), backgroundColor: Color(0xFFF8FAFC), keywords: ['сол', 'salt'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FontAwesomeIcons.wineBottle, color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: [ 'масло растительн', 'масло подсолнечн', 'растительное масло', 'подсолнечное масло', ],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FontAwesomeIcons.wineBottle, color: Color(0xFF65A30D), backgroundColor: Color(0xFFF7FEE7), keywords: ['масло оливков', 'оливковое масло', 'olive oil'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FaIconData(Icons.grain_rounded), color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['булгур', 'кускус', 'пшено', 'перловк', 'ячмен', 'манка'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFF92400E), backgroundColor: Color(0xFFFEF3C7), keywords: ['фасол', 'чечевиц', 'нут', 'горох сух', 'beans', 'lentils', 'chickpeas'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FaIconData(Icons.grain_rounded), color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['мюсли', 'гранол', 'хлопь', 'cereal', 'кукурузные хлопья'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FaIconData(Icons.ramen_dining_rounded), color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['доширак', 'роллтон', 'лапша быстр', 'instant noodles'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FaIconData(Icons.flare_rounded), color: Color(0xFF78716C), backgroundColor: Color(0xFFF5F5F4), keywords: ['дрожж', 'разрыхлител', 'ванилин', 'ванильн', 'yeast', 'сода пищев'],),
    const ProductItemPattern(category: ProductCategory.grocery, icon: FontAwesomeIcons.wineBottle, color: Color(0xFF475569), backgroundColor: Color(0xFFF1F5F9), keywords: ['уксус', 'vinegar', 'бальзамик'],),

    // ----------------------------------------------------
    // 8. СОУСЫ И СПЕЦИИ (SAUCES & SPICES)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.sauces, icon: FontAwesomeIcons.jar, color: Color(0xFFDC2626), backgroundColor: Color(0xFFFEF2F2), keywords: ['кетчуп', 'томатная паст', 'ketchup'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FontAwesomeIcons.jar, color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: ['майонез', 'mayonnaise', 'mayo'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FontAwesomeIcons.wineBottle, color: Color(0xFF374151), backgroundColor: Color(0xFFF3F4F6), keywords: ['соевый соус', 'терияки', 'soy sauce', 'teriyaki'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FontAwesomeIcons.jar, color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['горчиц', 'хрен', 'васаби', 'mustard', 'wasabi'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FaIconData(Icons.scatter_plot_rounded), color: Color(0xFF991B1B), backgroundColor: Color(0xFFFEF2F2), keywords: ['специ', 'приправ', 'черный перец', 'перец черн', 'spices', 'seasoning'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FaIconData(Icons.flare_rounded), color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['паприк', 'куркум', 'карри', 'curry', 'шафран', 'кориц'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FontAwesomeIcons.jar, color: Color(0xFFB91C1C), backgroundColor: Color(0xFFFEF2F2), keywords: ['соус', 'sauce', 'тар-тар', 'песто', 'pesto', 'сырный соус'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FontAwesomeIcons.fire, color: Color(0xFFDC2626), backgroundColor: Color(0xFFFEF2F2), keywords: ['табаско', 'шрирач', 'острый соус', 'sriracha', 'tabasco'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FontAwesomeIcons.jar, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['мед', 'мёд', 'honey'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FontAwesomeIcons.jar, color: Color(0xFFBE185D), backgroundColor: Color(0xFFFDF2F8), keywords: ['варень', 'джем', 'повидл', 'конфитюр', 'jam'],),
    const ProductItemPattern(category: ProductCategory.sauces, icon: FontAwesomeIcons.wineBottle, color: Color(0xFF7C3AED), backgroundColor: Color(0xFFFAF5FF), keywords: ['сироп', 'syrup'],),

    // ----------------------------------------------------
    // 9. СЛАДОСТИ И СНЕКИ (SWEETS & SNACKS)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.cubes, color: Color(0xFF78350F), backgroundColor: Color(0xFFFEF3C7), keywords: [ 'шоколад', 'chocolate', 'батончик', 'сникерс', 'альпен', 'милка', 'milka', 'kitkat', 'snickers', ],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.candyCane, color: Color(0xFFE11D48), backgroundColor: Color(0xFFFFF1F2), keywords: ['конфет', 'candy', 'леденец', 'чупа', 'барбарис'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.cookie, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['печень', 'cookie', 'cookies', 'бисквит', 'крекер', 'oreo'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.cakeCandles, color: Color(0xFFBE185D), backgroundColor: Color(0xFFFDF2F8), keywords: ['торт', 'cake', 'чизкейк', 'cheesecake', 'наполеон', 'медовик'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.cakeCandles, color: Color(0xFF9333EA), backgroundColor: Color(0xFFFAF5FF), keywords: ['пирожн', 'эклер', 'брауни', 'десерт', 'тирамису', 'pastry', 'brownie'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FaIconData(Icons.grid_view_rounded), color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['вафл', 'waffle', 'waffles'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.cookie, color: Color(0xFF78350F), backgroundColor: Color(0xFFFEF3C7), keywords: ['пряник', 'gingerbread'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.candyCane, color: Color(0xFFEC4899), backgroundColor: Color(0xFFFDF2F8), keywords: ['зефир', 'пастил', 'маршмеллоу', 'marshmallow'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.candyCane, color: Color(0xFF10B981), backgroundColor: Color(0xFFECFDF5), keywords: ['мармелад', 'жевательн мармелад', 'haribo', 'gummy'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.cubes, color: Color(0xFF854D0E), backgroundColor: Color(0xFFFEFCE8), keywords: ['халв', 'козинак', 'halva'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FaIconData(Icons.tapas_rounded), color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['чипс', 'chips', 'crisps', 'lays', 'pringles', 'начос', 'nachos'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FaIconData(Icons.tapas_rounded), color: Color(0xFFB45309), backgroundColor: Color(0xFFFFFBEB), keywords: ['сухарик', 'гренки', 'кириешк'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: ['попкорн', 'popcorn'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.seedling, color: Color(0xFF78350F), backgroundColor: Color(0xFFFEF3C7), keywords: [ 'орех', 'миндал', 'фундук', 'кешью', 'грецкий орех', 'фисташк', 'nuts', 'almond', 'cashew', ],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.seedling, color: Color(0xFF854D0E), backgroundColor: Color(0xFFFEFCE8), keywords: ['арахис', 'peanut'],),
    const ProductItemPattern(category: ProductCategory.sweets, icon: FontAwesomeIcons.seedling, color: Color(0xFF374151), backgroundColor: Color(0xFFF3F4F6), keywords: ['семечк', 'семена', 'тыквенные семечк', 'seeds'],),

    // ----------------------------------------------------
    // 10. НАПИТКИ И АЛКОГОЛЬ (BEVERAGES & DRINKS)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.beverages, icon: FontAwesomeIcons.glassWater, color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['вод', 'water', 'bonaqua', 'aquaminerale', 'evian', 'святой источник'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.bubble_chart_rounded), color: Color(0xFF06B6D4), backgroundColor: Color(0xFFECFEFF), keywords: ['минералк', 'минеральн', 'боржоми', 'borjomi', 'ессентуки'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.local_drink_rounded), color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['сок', 'juice', 'добрый', 'rich', 'j7', 'нектар'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.local_drink_rounded), color: Color(0xFF991B1B), backgroundColor: Color(0xFFFEF2F2), keywords: ['кола', 'cola', 'pepsi', 'coca-cola', 'добрый кола'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.local_drink_rounded), color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: ['лимонад', 'тархун', 'дюшес', 'lemonade', 'байкал', 'газировк'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FontAwesomeIcons.beerMugEmpty, color: Color(0xFF78350F), backgroundColor: Color(0xFFFEF3C7), keywords: ['квас', 'kvass'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.local_drink_rounded), color: Color(0xFFBE185D), backgroundColor: Color(0xFFFDF2F8), keywords: ['морс', 'компот'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.emoji_food_beverage_rounded), color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['холодный чай', 'lipton tea', 'nestea', 'fuze'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.local_drink_rounded), color: Color(0xFF0D9488), backgroundColor: Color(0xFFF0FDFA), keywords: ['тоник', 'tonic', 'schweppes'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.bolt_rounded), color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: ['энергетик', 'red bull', 'monster energy', 'burn', 'adrenalin', 'energy drink'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.sports_bar_rounded), color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['пив', 'beer', 'эль', 'лагер', 'stout', 'lager'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FontAwesomeIcons.wineGlass, color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['сидр', 'cider'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FontAwesomeIcons.wineGlass, color: Color(0xFF881337), backgroundColor: Color(0xFFFFF1F2), keywords: ['вин', 'wine', 'мерло', 'каберне', 'совиньон', 'кьянти'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FontAwesomeIcons.champagneGlasses, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['шампанск', 'просекко', 'игристое', 'champagne', 'prosecco'],),
    const ProductItemPattern(category: ProductCategory.beverages, icon: FaIconData(Icons.liquor_rounded), color: Color(0xFF475569), backgroundColor: Color(0xFFF1F5F9), keywords: ['водк', 'коньяк', 'виски', 'джин', 'ром', 'текил', 'vodka', 'whiskey', 'rum', 'gin'],),

    // ----------------------------------------------------
    // 11. ЧАЙ И КОФЕ (TEA & COFFEE)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.coffeeTea, icon: FontAwesomeIcons.leaf, color: Color(0xFF16A34A), backgroundColor: Color(0xFFF0FDF4), keywords: ['зеленый чай', 'зелёный чай', 'чай зелен', 'green tea', 'матча', 'matcha'],),
    const ProductItemPattern(category: ProductCategory.coffeeTea, icon: FaIconData(Icons.filter_vintage_rounded), color: Color(0xFF10B981), backgroundColor: Color(0xFFECFDF5), keywords: ['травяной чай', 'чай травян', 'ромашк', 'мята', 'мелисс', 'иван-чай', 'herbal tea'],),
    const ProductItemPattern(category: ProductCategory.coffeeTea, icon: FaIconData(Icons.emoji_food_beverage_rounded), color: Color(0xFF15803D), backgroundColor: Color(0xFFF0FDF4), keywords: ['чай', 'tea', 'гринфилд', 'greenfield', 'липтон', 'майский'],),
    const ProductItemPattern(category: ProductCategory.coffeeTea, icon: FontAwesomeIcons.mugSaucer, color: Color(0xFF78350F), backgroundColor: Color(0xFFFEF3C7), keywords: [ 'кофе', 'coffee', 'эспрессо', 'espresso', 'капучино', 'cappuccino', 'латте', 'latte', 'зерновой кофе', 'молотый кофе', ],),
    const ProductItemPattern(category: ProductCategory.coffeeTea, icon: FontAwesomeIcons.mugHot, color: Color(0xFF854D0E), backgroundColor: Color(0xFFFEFCE8), keywords: ['какао', 'горячий шоколад', 'несквик', 'nesquik', 'cocoa'],),
    const ProductItemPattern(category: ProductCategory.coffeeTea, icon: FontAwesomeIcons.mugHot, color: Color(0xFF78350F), backgroundColor: Color(0xFFFEF3C7), keywords: ['цикори', 'chicory'],),

    // ----------------------------------------------------
    // 12. ЗАМОРОЗКА И ПОЛУФАБРИКАТЫ (FROZEN FOODS)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.frozen, icon: FaIconData(Icons.takeout_dining_rounded), color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['пельмен', 'dumplings'],),
    const ProductItemPattern(category: ProductCategory.frozen, icon: FaIconData(Icons.takeout_dining_rounded), color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['вареник', 'хинкал', 'манты'],),
    const ProductItemPattern(category: ProductCategory.frozen, icon: FontAwesomeIcons.pizzaSlice, color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['пицц', 'pizza'],),
    const ProductItemPattern(category: ProductCategory.frozen, icon: FontAwesomeIcons.drumstickBite, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: ['наггетс', 'nuggets'],),
    const ProductItemPattern(category: ProductCategory.frozen, icon: FontAwesomeIcons.iceCream, color: Color(0xFFDB2777), backgroundColor: Color(0xFFFDF2F8), keywords: ['морожен', 'ice cream', 'пломбир', 'эскимо', 'сорбет', 'sorbet'],),
    const ProductItemPattern(category: ProductCategory.frozen, icon: FontAwesomeIcons.snowflake, color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['замороженные овощ', 'овощная смесь', 'заморозк', 'заморожен', 'frozen'],),
    const ProductItemPattern(category: ProductCategory.frozen, icon: FontAwesomeIcons.snowflake, color: Color(0xFFBE185D), backgroundColor: Color(0xFFFDF2F8), keywords: ['замороженные ягод', 'замороженная вишн', 'замороженная клубник'],),
    const ProductItemPattern(category: ProductCategory.frozen, icon: FaIconData(Icons.ac_unit_rounded), color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['лед пищев', 'лёд', 'кубики льда', 'ice cubes'],),
    const ProductItemPattern(category: ProductCategory.frozen, icon: FontAwesomeIcons.wheatAwn, color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['тесто', 'слоеное тесто', 'дрожжевое тесто', 'dough'],),

    // ----------------------------------------------------
    // 13. КОНСЕРВЫ (CANNED GOODS)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.canned, icon: FaIconData(Icons.inventory_2_rounded), color: Color(0xFF7F1D1D), backgroundColor: Color(0xFFFEF2F2), keywords: ['тушенк', 'мясные консерв', 'canned meat'],),
    const ProductItemPattern(category: ProductCategory.canned, icon: FaIconData(Icons.inventory_2_rounded), color: Color(0xFF15803D), backgroundColor: Color(0xFFF0FDF4), keywords: ['горошек консерв', 'бондюэль', 'bonduelle'],),
    const ProductItemPattern(category: ProductCategory.canned, icon: FaIconData(Icons.inventory_2_rounded), color: Color(0xFFCA8A04), backgroundColor: Color(0xFFFEFCE8), keywords: ['кукуруза консерв'],),
    const ProductItemPattern(category: ProductCategory.canned, icon: FaIconData(Icons.circle), color: Color(0xFF15803D), backgroundColor: Color(0xFFF0FDF4), keywords: ['оливк', 'маслин', 'olives'],),
    const ProductItemPattern(category: ProductCategory.canned, icon: FontAwesomeIcons.jar, color: Color(0xFF166534), backgroundColor: Color(0xFFF0FDF4), keywords: ['соленые огурц', 'маринованные огурц', 'pickles'],),
    const ProductItemPattern(category: ProductCategory.canned, icon: FontAwesomeIcons.jar, color: Color(0xFF65A30D), backgroundColor: Color(0xFFF7FEE7), keywords: ['квашеная капуст', 'sauerkraut', 'кимчи', 'kimchi', 'лечо'],),

    // ----------------------------------------------------
    // 14. БЫТОВАЯ ХИМИЯ И ГИГИЕНА (HOUSEHOLD & HYGIENE)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.soap_rounded), color: Color(0xFF6366F1), backgroundColor: Color(0xFFEEF2FF), keywords: ['мыл', 'soap'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.shower_rounded), color: Color(0xFF4F46E5), backgroundColor: Color(0xFFEEF2FF), keywords: ['шампун', 'shampoo', 'head & shoulders', 'pantene'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.shower_rounded), color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['гель для душ', 'shower gel'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.tooth, color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['паста зубн', 'toothpaste', 'colgate', 'blend-a-med', 'splat'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.tooth, color: Color(0xFF0D9488), backgroundColor: Color(0xFFF0FDFA), keywords: ['щетка зубн', 'зубная щетк', 'зубная нить', 'toothbrush'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.toiletPaper, color: Color(0xFF64748B), backgroundColor: Color(0xFFF8FAFC), keywords: ['бумага туалетн', 'туалетная бумаг', 'toilet paper', 'зева', 'zeva'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.toiletPaper, color: Color(0xFF64748B), backgroundColor: Color(0xFFF8FAFC), keywords: ['салфетк', 'полотенц бумажн', 'paper towels', 'tissue', 'бумажные салфетк'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.toiletPaper, color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['влажные салфетк', 'wipes', 'влажная туалетная'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.local_laundry_service_rounded), color: Color(0xFF2563EB), backgroundColor: Color(0xFFEFF6FF), keywords: [ 'порошок', 'гель для стирк', 'капсулы для стирк', 'стиральн', 'detergent', 'tide', 'ariel', 'persil', ],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.wash_rounded), color: Color(0xFF9333EA), backgroundColor: Color(0xFFFAF5FF), keywords: ['кондиционер для белья', 'ополаскивател', 'ленор', 'lenor', 'vernel'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.pumpSoap, color: Color(0xFF16A34A), backgroundColor: Color(0xFFF0FDF4), keywords: ['средство для посуд', 'fairy', 'фейри', 'dish soap'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.grid_view_rounded), color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['для посудомойк', 'finish', 'таблетки для посудомоечн', 'соль для посудомоечн'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.sprayCanSparkles, color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['domestos', 'доместос', 'для унитаз', 'чистящ', 'белизн', 'утёнок'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.sprayCanSparkles, color: Color(0xFF06B6D4), backgroundColor: Color(0xFFECFEFF), keywords: ['для стек', 'для окон', 'мистер мускул'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.cleaning_services_rounded), color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: ['губк', 'тряпк', 'микрофибр', 'sponge'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.delete_outline_rounded), color: Color(0xFF475569), backgroundColor: Color(0xFFF1F5F9), keywords: ['пакеты для мусор', 'мусорные пакет', 'trash bags'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.auto_awesome_rounded), color: Color(0xFF64748B), backgroundColor: Color(0xFFF8FAFC), keywords: ['фольг', 'пергамент', 'бумага для выпечк', 'пленка пищев', 'foil'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.sprayCanSparkles, color: Color(0xFF10B981), backgroundColor: Color(0xFFECFDF5), keywords: ['освежитель', 'air freshener', 'glade', 'air wick'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.face_retouching_natural_rounded), color: Color(0xFFDB2777), backgroundColor: Color(0xFFFDF2F8), keywords: ['крем для рук', 'крем для лиц', 'крем увлажняющ', 'nivea', 'лосьон'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.sanitizer_rounded), color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['дезодорант', 'антиперспирант', 'deodorant', 'rexona', 'axe'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FaIconData(Icons.circle), color: Color(0xFF64748B), backgroundColor: Color(0xFFF8FAFC), keywords: ['ватные диск', 'ватные палочк', 'cotton pads'],),

    // ----------------------------------------------------
    // 15. ДЕТСКИЕ ТОВАРЫ (BABY GOODS)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.baby, icon: FaIconData(Icons.baby_changing_station_rounded), color: Color(0xFF9333EA), backgroundColor: Color(0xFFFAF5FF), keywords: ['памперс', 'подгузник', 'diaper', 'diapers', 'huggies', 'pampers'],),
    const ProductItemPattern(category: ProductCategory.baby, icon: FaIconData(Icons.child_care_rounded), color: Color(0xFFA855F7), backgroundColor: Color(0xFFFAF5FF), keywords: ['детское пюре', 'детское питан', 'смесь детск', 'baby food', 'фрутоняня', 'агуша', 'hipp'],),
    const ProductItemPattern(category: ProductCategory.baby, icon: FontAwesomeIcons.baby, color: Color(0xFFEC4899), backgroundColor: Color(0xFFFDF2F8), keywords: ['соск', 'пустышк', 'бутылочк детск', 'прорезывател', 'pacifier'],),

    // ----------------------------------------------------
    // 16. ЗООТОВАРЫ (PET SUPPLIES)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.pets, icon: FontAwesomeIcons.cat, color: Color(0xFF0D9488), backgroundColor: Color(0xFFF0FDFA), keywords: [ 'корм для кош', 'для кошек', 'для котят', 'cat food', 'whiskas', 'purina', 'kitekat', 'felix', 'sheba', 'gourmet', 'вискас', ],),
    const ProductItemPattern(category: ProductCategory.pets, icon: FontAwesomeIcons.dog, color: Color(0xFFD97706), backgroundColor: Color(0xFFFFFBEB), keywords: [ 'корм для собак', 'для щенков', 'dog food', 'pedigree', 'chappi', 'pro plan dog', 'royal canin', 'пекинес', ],),
    const ProductItemPattern(category: ProductCategory.pets, icon: FontAwesomeIcons.bucket, color: Color(0xFF475569), backgroundColor: Color(0xFFF1F5F9), keywords: ['наполнитель', 'cat litter', 'древесный наполнитель'],),
    const ProductItemPattern(category: ProductCategory.pets, icon: FontAwesomeIcons.bone, color: Color(0xFFB45309), backgroundColor: Color(0xFFFFFBEB), keywords: ['лакомство для кош', 'лакомство для собак', 'кость для собак', 'dog treats'],),

    // ----------------------------------------------------
    // 17. АПТЕКА И ЗДОРОВЬЕ (PHARMACY & HEALTH)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.pharmacy, icon: FontAwesomeIcons.pills, color: Color(0xFFE11D48), backgroundColor: Color(0xFFFFF1F2), keywords: [ 'таблетк', 'pills', 'лекарств', 'medicine', 'аспирин', 'aspirin', 'парацетамол', 'paracetamol', 'ибупрофен', 'нурофен', ],),
    const ProductItemPattern(category: ProductCategory.pharmacy, icon: FaIconData(Icons.medication_rounded), color: Color(0xFF10B981), backgroundColor: Color(0xFFECFDF5), keywords: ['витамин', 'vitamin', 'vitamins', 'бад', 'омега-3', 'магний', 'd3'],),
    const ProductItemPattern(category: ProductCategory.pharmacy, icon: FontAwesomeIcons.bandage, color: Color(0xFFF43F5E), backgroundColor: Color(0xFFFFF1F2), keywords: ['пластыр', 'бинт', 'лейкопластыр', 'plaster', 'bandage', 'вата медицинск'],),
    const ProductItemPattern(category: ProductCategory.pharmacy, icon: FaIconData(Icons.medication_liquid_rounded), color: Color(0xFF0284C7), backgroundColor: Color(0xFFF0F9FF), keywords: ['капли в нос', 'спрей для нос', 'називин', 'капли глазн', 'тизин'],),
    const ProductItemPattern(category: ProductCategory.pharmacy, icon: FaIconData(Icons.sanitizer_rounded), color: Color(0xFF059669), backgroundColor: Color(0xFFECFDF5), keywords: ['антисептик', 'перекись водород', 'хлоргексидин', 'мирамистин'],),
    const ProductItemPattern(category: ProductCategory.pharmacy, icon: FaIconData(Icons.thermostat_rounded), color: Color(0xFFDC2626), backgroundColor: Color(0xFFFEF2F2), keywords: ['градусник', 'термометр', 'thermometer'],),

    // ----------------------------------------------------
    // 18. ТОВАРЫ ДЛЯ ДОМА И ПРОЧЕЕ (HOME & OTHER)
    // ----------------------------------------------------
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.batteryFull, color: Color(0xFFEAB308), backgroundColor: Color(0xFFFEFCE8), keywords: ['батарейк', 'battery', 'batteries', 'duracell', 'energizer', 'аккумулятор'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.lightbulb, color: Color(0xFFF59E0B), backgroundColor: Color(0xFFFFFBEB), keywords: ['лампочк', 'light bulb', 'bulb', 'ламп'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.fire, color: Color(0xFFEA580C), backgroundColor: Color(0xFFFFF7ED), keywords: ['спичк', 'зажигалк', 'matches', 'lighter'],),
    const ProductItemPattern(category: ProductCategory.household, icon: FontAwesomeIcons.bagShopping, color: Color(0xFF64748B), backgroundColor: Color(0xFFF8FAFC), keywords: ['пакет фасовочн', 'пакет-майк', 'пакеты для заморозк', 'zip-пакет'],),
    const ProductItemPattern(category: ProductCategory.other, icon: FaIconData(Icons.filter_vintage_rounded), color: Color(0xFFEC4899), backgroundColor: Color(0xFFFDF2F8), keywords: ['цветы', 'букет', 'розы', 'тюльпан', 'flowers'],),
  ];

  /// Общие правила сопоставления с базовыми категориями при отсутствии точечного совпадения.


/// Правила сопоставления по общим категориям.
final List<ProductCategoryPattern> productCategoryPatterns = [
    // 1. Молочные продукты
    const ProductCategoryPattern(category: ProductCategory.dairy, keywords: [ 'молок', 'milk', 'сыр', 'cheese', 'творог', 'творож', 'cottage', 'йогурт', 'yogurt', 'yoghurt', 'кефир', 'kefir', 'масло сливочн', 'butter', 'сметан', 'sour cream', 'сливк', 'cream', 'ряженк', 'сырок', 'брынз', 'моцарелл', 'mozzarella', 'пармезан', 'parmesan', 'гауда', 'gouda', 'чеддер', 'cheddar', 'сулугуни', 'фета', 'feta', 'сгущенк', 'сгущенн', 'айран', 'простокваш', 'маскарпоне', 'рикотта', ],),

    // 2. Хлеб и выпечка
    const ProductCategoryPattern(category: ProductCategory.bakery, keywords: [ 'хлеб', 'bread', 'батон', 'булк', 'булочк', 'bun', 'roll', 'багет', 'baguette', 'лаваш', 'croissant', 'круассан', 'пирог', 'pie', 'тост', 'toast', 'чиабатт', 'ciabatta', 'лепешк', 'пита', 'pita', 'бублик', 'бублич', 'сухар', 'сушк', 'баранк', 'выпечк', 'bakery', 'слойк', 'булоч', 'кекс', 'muffin', ],),

    // 3. Овощи и зелень
    const ProductCategoryPattern(category: ProductCategory.vegetables, keywords: [ 'картоф', 'картош', 'potato', 'помидор', 'томат', 'tomato', 'огурец', 'огурц', 'cucumber', 'морков', 'carrot', 'лук', 'onion', 'чеснок', 'garlic', 'перец болгар', 'перец свеж', 'капуст', 'cabbage', 'салат', 'lettuce', 'salad', 'зелен', 'укроп', 'петрушк', 'кинза', 'базилик', 'шпинат', 'spinach', 'броккол', 'broccoli', 'кабачок', 'кабачк', 'zucchini', 'баклажан', 'eggplant', 'свекл', 'beet', 'редис', 'репк', 'гриб', 'шампиньон', 'mushroom', 'овощ', 'vegetable', 'сельдерей', 'celery', 'авокадо', 'avocado', ],),

    // 4. Фрукты и ягоды
    const ProductCategoryPattern(category: ProductCategory.fruits, keywords: [ 'яблок', 'apple', 'банан', 'banana', 'апельсин', 'orange', 'мандарин', 'mandarin', 'tangerine', 'груш', 'pear', 'лимон', 'lemon', 'лайм', 'lime', 'виноград', 'grape', 'клубник', 'strawberry', 'малин', 'raspberry', 'голубик', 'blueberry', 'черник', 'ягод', 'berry', 'арбуз', 'watermelon', 'дын', 'melon', 'персик', 'peach', 'нектарин', 'nectarine', 'слив', 'plum', 'абрикос', 'apricot', 'ананас', 'pineapple', 'киви', 'kiwi', 'манго', 'mango', 'грейпфрут', 'grapefruit', 'гранат', 'pomegranate', 'вишн', 'черешн', 'cherry', 'фрукт', 'fruit', ],),

    // 5. Мясо и птица
    const ProductCategoryPattern(category: ProductCategory.meat, keywords: [ 'куриц', 'курин', 'цыпленок', 'chicken', 'мясо', 'meat', 'говядин', 'beef', 'свинин', 'pork', 'индейк', 'turkey', 'фарш', 'mince', 'ground', 'стейк', 'steak', 'сосиск', 'sausage', 'колбас', 'ветчин', 'ham', 'бекон', 'bacon', 'сардельк', 'шницель', 'котлет', 'паштет', 'буженин', 'карбонад', 'баранин', 'lamb', 'утка', 'duck', 'филе курин', 'филе индейк', 'грудк', 'крылышк', ],),

    // 6. Рыба и морепродукты
    const ProductCategoryPattern(category: ProductCategory.fish, keywords: [ 'рыб', 'fish', 'лосос', 'salmon', 'форел', 'trout', 'тунец', 'tuna', 'треск', 'cod', 'минтай', 'сельдь', 'селедк', 'herring', 'скумбри', 'mackerel', 'креветк', 'shrimp', 'prawn', 'кальмар', 'squid', 'миди', 'mussel', 'краб', 'crab', 'морепродукт', 'seafood', 'икра', 'caviar', 'осетр', 'горбуш', 'семг', ],),

    // 7. Напитки
    const ProductCategoryPattern(category: ProductCategory.beverages, keywords: [ 'вод', 'water', 'сок', 'juice', 'газировк', 'soda', 'кола', 'cola', 'pepsi', 'квас', 'морс', 'компот', 'лимонад', 'lemonade', 'минералк', 'минеральн', 'напиток', 'beverage', 'drink', 'тоник', 'энергетик', 'red bull', 'monster energy', ],),

    // 8. Чай и кофе
    const ProductCategoryPattern(category: ProductCategory.coffeeTea, keywords: [ 'чай', 'tea', 'кофе', 'coffee', 'какао', 'cocoa', 'цикорий', 'эспрессо', 'espresso', 'капучино', 'cappuccino', 'латте', 'latte', 'зерновой кофе', 'молотый кофе', 'зеленый чай', 'черный чай', ],),

    // 9. Бакалея и крупы
    const ProductCategoryPattern(category: ProductCategory.grocery, keywords: [ 'макарон', 'паста', 'pasta', 'спагетти', 'spaghetti', 'рис', 'rice', 'гречк', 'гречнев', 'buckwheat', 'овсянк', 'геркулес', 'oats', 'oatmeal', 'мук', 'flour', 'сахар', 'sugar', 'сол', 'salt', 'перловк', 'пшено', 'булгур', 'кускус', 'couscous', 'хлопь', 'cereal', 'масло растительн', 'масло подсолнечн', 'масло оливков', 'oil', 'olive oil', 'кукурузн', 'горох', 'фасол', 'beans', 'чечевиц', 'lentils', 'яйц', 'egg', 'eggs', ],),

    // 10. Сладости и снеки
    const ProductCategoryPattern(category: ProductCategory.sweets, keywords: [ 'шоколад', 'chocolate', 'конфет', 'candy', 'торт', 'cake', 'пирожн', 'pastry', 'печень', 'cookie', 'cookies', 'бисквит', 'вафл', 'waffle', 'пряник', 'мармелад', 'зефир', 'халв', 'морожен', 'ice cream', 'чипс', 'chips', 'crisps', 'попкорн', 'popcorn', 'орех', 'nuts', 'арахис', 'peanut', 'миндал', 'almond', 'фундук', 'семечк', 'seeds', 'батончик', 'snack', 'снек', 'десерт', ],),

    // 11. Заморозка
    const ProductCategoryPattern(category: ProductCategory.frozen, keywords: [ 'пельмен', 'dumplings', 'вареник', 'блинчик', 'заморозк', 'заморожен', 'frozen', 'наггетс', 'nuggets', 'пицц', 'pizza', 'крабовые палочк', ],),

    // 12. Консервы
    const ProductCategoryPattern(category: ProductCategory.canned, keywords: [ 'консерв', 'canned', 'тушенк', 'шпрот', 'сардин', 'горошек консерв', 'зеленый горошек', 'кукуруза консерв', 'оливк', 'olives', 'маслин', 'лечо', 'шпроты', ],),

    // 13. Соусы и приправы
    const ProductCategoryPattern(category: ProductCategory.sauces, keywords: [ 'кетчуп', 'ketchup', 'майонез', 'mayonnaise', 'mayo', 'соус', 'sauce', 'горчиц', 'mustard', 'хрен', 'уксус', 'vinegar', 'соевый соус', 'soy sauce', 'специ', 'spices', 'приправ', 'seasoning', 'перец черн', ],),

    // 14. Бытовая химия и гигиена
    const ProductCategoryPattern(category: ProductCategory.household, keywords: [ 'мыл', 'soap', 'шампун', 'shampoo', 'гель для душ', 'гель для стирк', 'порошок', 'detergent', 'паста зубн', 'toothpaste', 'щетка зубн', 'toothbrush', 'салфетк', 'wipes', 'tissue', 'бумага туалетн', 'toilet paper', 'полотенц бумажн', 'paper towels', 'губк', 'sponge', 'средство для мытья', 'пакеты для мусор', 'trash bags', 'белизн', 'кондиционер для белья', 'освежитель', 'чистящ', 'фольг', 'пленка пищев', ],),

    // 15. Детские товары
    const ProductCategoryPattern(category: ProductCategory.baby, keywords: [ 'памперс', 'подгузник', 'diaper', 'diapers', 'детское питан', 'детское пюре', 'смесь детск', 'baby food', 'соск', 'бутылочк детск', ],),

    // 16. Товары для животных
    const ProductCategoryPattern(category: ProductCategory.pets, keywords: [ 'корм для кош', 'корм для собак', 'cat food', 'dog food', 'наполнитель', 'cat litter', 'лакомство для кош', 'лакомство для собак', 'whiskas', 'purina', 'kitekat', 'pedigree', 'chappi', 'pro plan', ],),

    // 17. Аптека и здоровье
    const ProductCategoryPattern(category: ProductCategory.pharmacy, keywords: [ 'витамин', 'vitamin', 'таблетк', 'pills', 'пластыр', 'plaster', 'бинт', 'bandage', 'аспирин', 'aspirin', 'парацетамол', 'paracetamol', 'лекарств', 'medicine', 'капли', 'мазь', 'спрей', ],),
  ];

  /// Определяет категорию и схематическую иконку по названию товара.
