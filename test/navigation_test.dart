import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terrapeer_mobile/core/router/app_destinations.dart';
import 'package:terrapeer_mobile/core/router/app_routes.dart';
import 'package:terrapeer_mobile/features/garden_journal/presentation/pages/garden_journal_page.dart';
import 'package:terrapeer_mobile/features/plant_care/presentation/pages/plant_care_page.dart';

import 'helpers/test_app.dart';

void main() {
  testWidgets('home lists every module', (tester) async {
    await pumpTerraPeer(tester);
    expect(find.text('Selamat datang di TerraPeer'), findsOneWidget);
    for (final d in moduleDestinations) {
      expect(find.text(d.label), findsOneWidget);
    }
  });
  testWidgets('phone: drawer navigates to every module page', (tester) async {
    await pumpTerraPeer(tester);
    for (final d in moduleDestinations) {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationDrawer),
          matching: find.text(d.label),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, d.label), findsOneWidget);
      expect(find.byType(NavigationDrawer), findsNothing);
      if (d.label == 'Garden Setup') {
        expect(find.text('Atur tempat kamu menanam'), findsOneWidget);
        expect(find.text('Belum ada ruang tanam.'), findsOneWidget);
      } else if (d.path == AppRoutes.myPlants) {
        expect(find.text('Tomat balkon'), findsOneWidget); // the real module
      } else if (d.label == 'Garden Planning') {
        expect(find.text('Find plants for your city'), findsOneWidget);
      } else if (d.label == 'Plant Care') {
        expect(find.byType(PlantCarePage), findsOneWidget);
      } else if (d.path == AppRoutes.gardenJournal) {
        expect(find.byType(GardenJournalPage), findsOneWidget);
      }
    }
  });
  testWidgets('home card opens its module', (tester) async {
    await pumpTerraPeer(tester);
    await tester.tap(find.text('My Plants'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'My Plants'), findsOneWidget);
    expect(find.text('Tomat balkon'), findsOneWidget);
  });
  testWidgets('tablet: navigation rail replaces the drawer', (tester) async {
    await pumpTerraPeer(tester, size: tabletSize);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byTooltip('Open navigation menu'), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Plant Care'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PlantCarePage), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Plant Care'), findsOneWidget);
    expect(find.text('Jadwal hari ini'), findsOneWidget);
  });
}
