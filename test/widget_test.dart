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

  testWidgets('phone layout pages six wallpapers at a time', (
    WidgetTester tester,
  ) async {
    // Narrow but tall surface: phone layout, folder section in view.
    tester.view.physicalSize = const Size(400, 2400);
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
    // A portrait window shows the image as it is; nothing is turned.
    expect(find.byType(RotatedBox), findsNothing);

    // Three columns by two rows on a phone: 30 images make five pages.
    final semantics = tester.ensureSemantics();
    expect(find.text('1/5'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Use .+ as wallpaper$')),
      findsNWidgets(6),
    );

    // Drag most of a page width, starting inside the pager so the gesture
    // stays on screen now that the page is only ~360px wide.
    final pager = tester.getRect(find.byType(PageView));
    await tester.flingFrom(
      pager.centerRight - const Offset(24, 0),
      Offset(-(pager.width * 0.7), 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('2/5'), findsOneWidget);

    semantics.dispose();
  });

  testWidgets('tablet layout puts the gallery beside the controls', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const WallpaperApp());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();

    // Both panes are on screen at once, painted side by side.
    final preview = tester.getRect(find.byType(PageView));
    final controls = tester.getRect(find.text('Apply to'));
    expect(controls.right, lessThan(preview.left));

    // Landscape window: the preview is turned a quarter turn, matching what
    // WallpaperApplier sets on a wide display.
    expect(
      find.descendant(
        of: find.byType(RotatedBox),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );

    // The wider pane fits four columns by two rows: 30 images = four pages.
    final semantics = tester.ensureSemantics();
    expect(find.text('1/4'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Use .+ as wallpaper$')),
      findsNWidgets(8),
    );

    // Pagination and the footer note are inside the window, so the gallery
    // pane needs no vertical scrolling.
    final footer = tester.getRect(find.textContaining('Tap any image'));
    expect(footer.bottom, lessThanOrEqualTo(768.0));
    semantics.dispose();
  });

  testWidgets('portrait tablet keeps the preview upright', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const WallpaperApp());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();

    // Wide layout, but taller than wide: no quarter turn.
    expect(find.text('Wallpaper folder'), findsOneWidget);
    expect(find.byType(RotatedBox), findsNothing);
  });

  testWidgets('large landscape tablet fits five columns without scrolling', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const WallpaperApp());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();

    // Five columns by two rows: 30 images = three pages.
    final semantics = tester.ensureSemantics();
    expect(find.text('1/3'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Use .+ as wallpaper$')),
      findsNWidgets(10),
    );
    expect(
      tester.getRect(find.textContaining('Tap any image')).bottom,
      lessThanOrEqualTo(800.0),
    );
    semantics.dispose();
  });
}
