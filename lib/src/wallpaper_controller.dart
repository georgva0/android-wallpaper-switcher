import 'dart:async';

import 'package:flutter/widgets.dart';

import 'wallpaper_catalog.dart';
import 'wallpaper_platform.dart';

/// Glue between the bundled wallpaper folder, the Android scheduling service
/// and the UI.
class WallpaperController extends ChangeNotifier with WidgetsBindingObserver {
  WallpaperController({WallpaperPlatform? platform, WallpaperCatalog? catalog})
    : _platform = platform ?? WallpaperPlatform(),
      _catalog = catalog ?? const WallpaperCatalog();

  final WallpaperPlatform _platform;
  final WallpaperCatalog _catalog;

  StreamSubscription<RotationSnapshot>? _subscription;
  List<String> _wallpapers = const <String>[];
  RotationSnapshot _snapshot = const RotationSnapshot.empty();
  bool _isLoading = true;
  bool _nativeAvailable = false;
  String? _statusMessage;

  List<String> get wallpapers => _wallpapers;
  bool get isLoading => _isLoading;

  /// False when the native channel is missing (tests, desktop previews).
  bool get isNativeAvailable => _nativeAvailable;

  bool get rotationEnabled => _snapshot.rotationEnabled;
  bool get exactAlarmsAllowed => _snapshot.exactAlarmsAllowed;
  bool get lockScreenEnabled => _snapshot.lockScreenEnabled;
  DateTime? get nextChangeAt => _snapshot.nextChangeAt;
  DateTime? get lastChangeAt => _snapshot.lastChangeAt;
  String? get statusMessage => _statusMessage;
  int get activeIndex => _snapshot.activeIndex;

  String? get activeWallpaper {
    final index = activeIndex;
    if (index < 0 || index >= _wallpapers.length) {
      return null;
    }
    return _wallpapers[index];
  }

  /// Image shown in the hero card: the applied one, or a preview otherwise.
  String? get previewWallpaper =>
      activeWallpaper ?? (_wallpapers.isEmpty ? null : _wallpapers.first);

  Future<void> initialize() async {
    WidgetsBinding.instance.addObserver(this);
    _subscription = _platform.changes.listen(_handleNativeChange);

    try {
      _wallpapers = await _catalog.load();
    } catch (error) {
      debugPrint('Could not read the wallpaper folder: $error');
      _wallpapers = const <String>[];
    }

    final snapshot = await _platform.syncCatalog(paths: _wallpapers);
    _nativeAvailable = _platform.isReachable;
    if (snapshot != null) {
      _snapshot = snapshot;
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Re-reads the native state, e.g. after returning from the background.
  Future<void> refresh() async {
    final snapshot = await _platform.syncCatalog(
      paths: _wallpapers,
      activeIndex: activeIndex >= 0 ? activeIndex : null,
    );
    _nativeAvailable = _platform.isReachable;
    if (snapshot != null) {
      _snapshot = snapshot;
    }
    notifyListeners();
  }

  Future<void> applyNow(int index) async {
    if (index < 0 || index >= _wallpapers.length) {
      return;
    }
    final result = await _platform.applyIndex(index);
    if (result == null) {
      _statusMessage = 'Wallpaper changes need the Android build.';
      notifyListeners();
      return;
    }
    _nativeAvailable = _platform.isReachable;
    _snapshot = result.snapshot;
    _statusMessage = result.succeeded
        ? '${WallpaperCatalog.displayName(_wallpapers[index])} is now your wallpaper.'
        : 'Android could not apply that image.';
    notifyListeners();
  }

  Future<void> setRotation(bool enabled) async {
    final snapshot = await _platform.setRotation(enabled: enabled);
    if (snapshot == null) {
      _statusMessage = 'Wallpaper changes need the Android build.';
      notifyListeners();
      return;
    }
    _nativeAvailable = _platform.isReachable;
    _snapshot = snapshot;
    _statusMessage = enabled
        ? 'Daily rotation is on. Next change at 00:00.'
        : 'Daily rotation is off.';
    notifyListeners();
  }

  /// Switches between "home screen only" and "home and lock screen".
  Future<void> setLockScreen(bool enabled) async {
    final snapshot = await _platform.setLockScreen(enabled: enabled);
    if (snapshot == null) {
      _statusMessage = 'Wallpaper changes need the Android build.';
      notifyListeners();
      return;
    }
    _nativeAvailable = _platform.isReachable;
    _snapshot = snapshot;
    _statusMessage = enabled
        ? 'Wallpapers now cover the home and lock screens.'
        : 'Wallpapers now cover the home screen only.';
    notifyListeners();
  }

  Future<void> openExactAlarmSettings() async {
    final opened = await _platform.openExactAlarmSettings();
    _statusMessage = opened
        ? 'Allow "Alarms & reminders" so the change is never delayed.'
        : 'Exact alarms are already available on this device.';
    notifyListeners();
  }

  void _handleNativeChange(RotationSnapshot snapshot) {
    _snapshot = snapshot;
    final index = snapshot.activeIndex;
    if (index >= 0 && index < _wallpapers.length) {
      _statusMessage =
          'Midnight rotation applied: ${WallpaperCatalog.displayName(_wallpapers[index])}.';
    }
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _platform.dispose();
    super.dispose();
  }
}
