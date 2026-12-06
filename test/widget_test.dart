import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallpaper_app/main.dart';
import 'package:wallpaper_app/src/formatting.dart';
import 'package:wallpaper_app/src/wallpaper_catalog.dart';

void main() {
  group('formatting', () {
    test('formats a date with weekday, day, month and time', () {
      expect(formatDateTime(DateTime(2026, 12, 6, 0, 0)), 'Sun 6 Dec, 00:00');
    });

    test('formats a countdown in hours and minutes', () {
      final now = DateTime(2026, 12, 5, 19, 40);
      expect(formatCountdown(DateTime(2026, 12, 6), now: now), '4h 20m');
    });

    test('formats a countdown in days', () {
      final now = DateTime(2026, 12, 5, 19, 40);
      expect(formatCountdown(DateTime(2026, 12, 7, 20, 40), now: now), '2d 1h');
    });
  });

  group('WallpaperCatalog.displayName', () {
    test('strips the numeric prefix, dashes and extension', () {
      expect(
        WallpaperCatalog.displayName('assets/wallpapers/03-forest.jpg'),
        'Forest',
      );
      expect(
        WallpaperCatalog.displayName('assets/wallpapers/02-night-sky.jpg'),
        'Night Sky',
      );
    });
  });

  testWidgets('home screen renders the bundled wallpaper folder', (
    WidgetTester tester,
  ) async {
    // Tall phone-sized surface so the folder section is laid out.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const WallpaperApp());
    // Reading the asset manifest is real I/O, which fake-async pumps do not
    // drive; give it a moment of real time and then rebuild.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();

    expect(find.text('Midnight Wallpaper'), findsWidgets);
    expect(find.text('Wallpaper folder'), findsOneWidget);
    // 6 sample images ship in assets/wallpapers/.
    expect(find.text('6 images'), findsOneWidget);
    // Native scheduling is unavailable in the test host.
    expect(find.text('Preview mode'), findsOneWidget);
  });
}
