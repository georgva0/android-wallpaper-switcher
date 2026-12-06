import 'package:flutter/services.dart';

/// Discovers the bundled wallpapers at runtime from the asset manifest, so the
/// only thing needed to add a wallpaper is dropping a file into
/// `assets/wallpapers/`.
class WallpaperCatalog {
  const WallpaperCatalog({this.folder = defaultFolder});

  static const String defaultFolder = 'assets/wallpapers/';
  static const Set<String> _imageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  };

  final String folder;

  Future<List<String>> load({AssetBundle? bundle}) async {
    final manifest = await AssetManifest.loadFromAssetBundle(
      bundle ?? rootBundle,
    );
    final entries = manifest.listAssets().where((asset) {
      if (!asset.startsWith(folder)) {
        return false;
      }
      final name = asset.toLowerCase();
      return _imageExtensions.any(name.endsWith);
    }).toList()..sort();
    return entries;
  }

  /// `assets/wallpapers/03-forest.jpg` -> `Forest`
  static String displayName(String assetPath) {
    final fileName = assetPath.split('/').last;
    final dot = fileName.lastIndexOf('.');
    var name = dot > 0 ? fileName.substring(0, dot) : fileName;
    name = name.replaceFirst(RegExp(r'^[0-9]+[-_ ]*'), '');
    name = name.replaceAll(RegExp(r'[-_]+'), ' ').trim();
    if (name.isEmpty) {
      return fileName;
    }
    return name
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? word
              : word[0].toUpperCase() + word.substring(1).toLowerCase(),
        )
        .join(' ');
  }
}
