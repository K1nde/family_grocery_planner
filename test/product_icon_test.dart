import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:family_grocery_planner/features/items/utils/product_icon_resolver.dart';

void main() {
  testWidgets('Test FaIcon with Material Icon wrapped in FaIconData', (tester) async {
    const icon = FaIconData(Icons.egg_rounded);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FaIcon(icon),
        ),
      ),
    );
    expect(find.byType(FaIcon), findsOneWidget);
  });

  group('ProductIconResolver 200+ icons tests', () {
    test('User explicit cases: potato is not carrot, milk is not cheese', () {
      final potato = ProductIconResolver.resolve('potato');
      final carrot = ProductIconResolver.resolve('carrot');
      final milk = ProductIconResolver.resolve('milk');
      final cheese = ProductIconResolver.resolve('cheese');

      // Potato must not have carrot icon
      expect(potato.icon, isNot(equals(carrot.icon)));
      expect(carrot.icon, equals(FontAwesomeIcons.carrot));

      // Milk must not have cheese icon
      expect(milk.icon, isNot(equals(cheese.icon)));
      expect(cheese.icon, equals(FontAwesomeIcons.cheese));
    });

    test('Russian equivalents: картошка vs морковь, молоко vs сыр', () {
      final kartoshka = ProductIconResolver.resolve('картошка');
      final morkov = ProductIconResolver.resolve('морковь');
      final moloko = ProductIconResolver.resolve('молоко 3.2%');
      final syr = ProductIconResolver.resolve('сыр российский');

      expect(kartoshka.icon, isNot(equals(morkov.icon)));
      expect(morkov.icon, equals(FontAwesomeIcons.carrot));

      expect(moloko.icon, isNot(equals(syr.icon)));
      expect(syr.icon, equals(FontAwesomeIcons.cheese));
    });

    test('Specific food icons resolution check', () {
      final egg = ProductIconResolver.resolve('яйца С0 10шт');
      final bread = ProductIconResolver.resolve('хлеб бородинский');
      final chicken = ProductIconResolver.resolve('куриное филе');
      final beef = ProductIconResolver.resolve('говядина вырезка');
      final fish = ProductIconResolver.resolve('треска филе');
      final shrimp = ProductIconResolver.resolve('креветки королевские');
      final tea = ProductIconResolver.resolve('чай зеленый');
      final coffee = ProductIconResolver.resolve('кофе зерновой');
      final water = ProductIconResolver.resolve('вода святой источник');
      final beer = ProductIconResolver.resolve('пиво светлое');
      final wine = ProductIconResolver.resolve('вино сухое');
      final catFood = ProductIconResolver.resolve('корм для кошек whiskas');
      final dogFood = ProductIconResolver.resolve('корм для собак pedigree');
      final soap = ProductIconResolver.resolve('мыло туалетное');
      final toiletPaper = ProductIconResolver.resolve('бумага туалетная zeva');
      final diaper = ProductIconResolver.resolve('подгузники pampers');
      final pills = ProductIconResolver.resolve('таблетки парацетамол');
      final battery = ProductIconResolver.resolve('батарейки duracell');

      expect(egg.icon, equals(const FaIconData(Icons.egg_rounded)));
      expect(bread.icon, equals(FontAwesomeIcons.breadSlice));
      expect(chicken.icon, equals(FontAwesomeIcons.drumstickBite));
      expect(beef.icon, equals(FontAwesomeIcons.cow));
      expect(fish.icon, equals(FontAwesomeIcons.fish));
      expect(shrimp.icon, equals(FontAwesomeIcons.shrimp));
      expect(tea.icon, equals(FontAwesomeIcons.leaf));
      expect(coffee.icon, equals(FontAwesomeIcons.mugSaucer));
      expect(water.icon, equals(FontAwesomeIcons.glassWater));
      expect(beer.icon, equals(const FaIconData(Icons.sports_bar_rounded)));
      expect(wine.icon, equals(FontAwesomeIcons.wineGlass));
      expect(soap.icon, equals(const FaIconData(Icons.soap_rounded)));
      expect(diaper.icon, equals(const FaIconData(Icons.baby_changing_station_rounded)));
      expect(catFood.icon, equals(FontAwesomeIcons.cat));
      expect(dogFood.icon, equals(FontAwesomeIcons.dog));
      expect(toiletPaper.icon, equals(FontAwesomeIcons.toiletPaper));
      expect(pills.icon, equals(FontAwesomeIcons.pills));
      expect(battery.icon, equals(FontAwesomeIcons.batteryFull));
    });

    test('Fallback to other for unknown random string', () {
      final unknown = ProductIconResolver.resolve('абвгдеёжзийклмноп');
      expect(unknown.category, equals(ProductCategory.other));
      expect(unknown.icon, equals(FontAwesomeIcons.basketShopping));
    });
  });
}
