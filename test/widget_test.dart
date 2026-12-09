import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallpaper_app/main.dart';
import 'package:wallpaper_app/src/formatting.dart';
import 'package:wallpaper_app/src/wallpaper_catalog.dart';
import 'package:wallpaper_app/src/wallpaper_platform.dart';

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

  group('RotationSnapshot', () {
    test('defaults to covering the lock screen', () {
      expect(RotationSnapshot.fromMap(const {}).lockScreenEnabled, isTrue);
    });

    test('reads the lock screen preference from the native snapshot', () {
      final snapshot = RotationSnapshot.fromMap(const {
        'activeIndex': 2,
        'rotationEnabled': true,
        'lockScreenEnabled': false,
        'wallpaperCount': 6,
      });
      expect(snapshot.lockScreenEnabled, isFalse);
      expect(snapshot.activeIndex, 2);
      expect(snapshot.rotationEnabled, isTrue);
      expect(snapshot.wallpaperCount, 6);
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
    // 30 sample images ship in assets/wallpapers/.
    expect(find.text('30 images'), findsOneWidget);
    // The home/lock screen choice is offered to the user.
    expect(find.text('Apply to'), findsOneWidget);
    expect(find.text('Home only'), findsOneWidget);
    expect(find.text('Home + Lock'), findsOneWidget);
    // Native scheduling is unavailable in the test host.
    expect(find.text('Preview mode'), findsOneWidget);

    // The gallery pages six at a time, so 30 images make five pages.
    final semantics = tester.ensureSemantics();
    expect(find.text('1/5'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Use .+ as wallpaper$')),
      findsNWidgets(6),
    );

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('2/5'), findsOneWidget);

    semantics.dispose();
  });
}
