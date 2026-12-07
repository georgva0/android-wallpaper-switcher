import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A read-only view of the rotation state that is owned by the Android side.
///
/// The native layer is the source of truth because the midnight alarm can fire
/// while the Flutter UI is not running.
@immutable
class RotationSnapshot {
  const RotationSnapshot({
    required this.activeIndex,
    required this.rotationEnabled,
    required this.wallpaperCount,
    required this.exactAlarmsAllowed,
    this.lockScreenEnabled = true,
    this.nextChangeAt,
    this.lastChangeAt,
  });

  const RotationSnapshot.empty()
    : activeIndex = -1,
      rotationEnabled = false,
      wallpaperCount = 0,
      exactAlarmsAllowed = false,
      lockScreenEnabled = true,
      nextChangeAt = null,
      lastChangeAt = null;

  factory RotationSnapshot.fromMap(Map<Object?, Object?> map) {
    int readInt(String key) => (map[key] as num?)?.toInt() ?? 0;
    DateTime? readTime(String key) {
      final millis = readInt(key);
      return millis > 0 ? DateTime.fromMillisecondsSinceEpoch(millis) : null;
    }

    return RotationSnapshot(
      activeIndex: readInt('activeIndex'),
      rotationEnabled: map['rotationEnabled'] == true,
      wallpaperCount: readInt('wallpaperCount'),
      exactAlarmsAllowed: map['exactAlarmsAllowed'] == true,
      lockScreenEnabled: map['lockScreenEnabled'] != false,
      nextChangeAt: readTime('nextChangeAtMillis'),
      lastChangeAt: readTime('lastChangeAtMillis'),
    );
  }

  /// Index into the wallpaper list that is currently on the home and lock
  /// screens.
  final int activeIndex;
  final bool rotationEnabled;
  final int wallpaperCount;

  /// False on Android 12+ until the user grants the "alarms & reminders"
  /// permission, which is what makes the change happen exactly at 00:00.
  final bool exactAlarmsAllowed;

  /// Whether the wallpaper is applied to the lock screen as well as the home
  /// screen.
  final bool lockScreenEnabled;

  final DateTime? nextChangeAt;
  final DateTime? lastChangeAt;
}

/// Result of asking Android to apply one wallpaper right now.
@immutable
class WallpaperApplyResult {
  const WallpaperApplyResult({required this.snapshot, required this.succeeded});

  final RotationSnapshot snapshot;
  final bool succeeded;
}

/// Thin wrapper around the `wallpaper_app/control` method channel.
///
/// Everything Android-specific (setting the wallpaper, scheduling the midnight
/// alarm) is implemented in `android/app/src/main/kotlin`.
class WallpaperPlatform {
  WallpaperPlatform({MethodChannel? channel, TargetPlatform? platform})
    : _channel = channel ?? const MethodChannel(channelName),
      _platform = platform ?? defaultTargetPlatform;

  static const String channelName = 'wallpaper_app/control';

  final MethodChannel _channel;
  final TargetPlatform _platform;
  final StreamController<RotationSnapshot> _changes =
      StreamController<RotationSnapshot>.broadcast();

  bool _handlerInstalled = false;
  bool _reachable = false;

  /// Whether this build can set wallpapers at all (Android only).
  bool get isSupported => _platform == TargetPlatform.android;

  /// True once a call to the native side has succeeded.
  bool get isReachable => _reachable;

  /// Fires when the midnight alarm replaces the wallpaper while the app runs.
  Stream<RotationSnapshot> get changes => _changes.stream;

  void _installHandler() {
    if (_handlerInstalled || !isSupported) {
      return;
    }
    _handlerInstalled = true;
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'onWallpaperChanged') {
        final map = (call.arguments as Map<Object?, Object?>?) ?? const {};
        _changes.add(RotationSnapshot.fromMap(map));
      }
    });
  }

  Future<RotationSnapshot?> snapshot() async {
    _installHandler();
    return _invoke('snapshot');
  }

  /// Hands the ordered list of asset paths to the native side so the alarm can
  /// rotate through them even when the app is closed.
  Future<RotationSnapshot?> syncCatalog({
    required List<String> paths,
    int? activeIndex,
  }) async {
    _installHandler();
    return _invoke('syncCatalog', {'paths': paths, 'activeIndex': activeIndex});
  }

  Future<WallpaperApplyResult?> applyIndex(int index) async {
    _installHandler();
    final result = await _invokeMap('applyIndex', {'index': index});
    if (result == null) {
      return null;
    }
    return WallpaperApplyResult(
      snapshot: RotationSnapshot.fromMap(result),
      succeeded: result['applied'] == true,
    );
  }

  Future<RotationSnapshot?> setRotation({required bool enabled}) async {
    _installHandler();
    return _invoke('setRotation', {'enabled': enabled});
  }

  /// Chooses whether the lock screen follows the home screen. The native side
  /// re-applies the current image so the change is visible immediately.
  Future<RotationSnapshot?> setLockScreen({required bool enabled}) async {
    _installHandler();
    return _invoke('setLockScreen', {'enabled': enabled});
  }

  Future<bool> openExactAlarmSettings() async {
    if (!isSupported) {
      return false;
    }
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openExactAlarmSettings',
      );
      return opened ?? false;
    } on PlatformException catch (error) {
      debugPrint('Could not open the alarm settings screen: ${error.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<RotationSnapshot?> _invoke(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    final map = await _invokeMap(method, arguments);
    return map == null ? null : RotationSnapshot.fromMap(map);
  }

  Future<Map<Object?, Object?>?> _invokeMap(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    if (!isSupported) {
      return null;
    }
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        method,
        arguments,
      );
      _reachable = true;
      return result;
    } on MissingPluginException {
      // Happens in `flutter test` / on unsupported platforms.
      return null;
    } on PlatformException catch (error) {
      debugPrint('Native call "$method" failed: ${error.message}');
      return null;
    }
  }

  Future<void> dispose() => _changes.close();
}
