import 'package:material_ui/material_ui.dart';

import 'formatting.dart';
import 'wallpaper_catalog.dart';
import 'wallpaper_controller.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.controller});

  final WallpaperController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final wallpapers = controller.wallpapers;
        final theme = Theme.of(context);

        return Scaffold(
          body: RefreshIndicator(
            onRefresh: controller.refresh,
            child: CustomScrollView(
              slivers: <Widget>[
                SliverAppBar.large(
                  title: const Text('Midnight Wallpaper'),
                  actions: <Widget>[
                    IconButton(
                      tooltip: 'Alarm settings',
                      onPressed: controller.openExactAlarmSettings,
                      icon: const Icon(Icons.alarm_rounded),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Text(
                      'Your home and lock screens pick a new image from the '
                      'folder below every night at 00:00 device time.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
                if (controller.isLoading)
                  const SliverToBoxAdapter(child: _LoadingCard())
                else ...<Widget>[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _PreviewCard(controller: controller),
                    ),
                  ),
                  if (!controller.isNativeAvailable)
                    const SliverToBoxAdapter(
                      child: _Banner(
                        icon: Icons.devices_other_rounded,
                        title: 'Preview mode',
                        message:
                            'Wallpaper changes only work in the Android build. '
                            'Everything else is ready to go.',
                      ),
                    )
                  else if (!controller.exactAlarmsAllowed)
                    SliverToBoxAdapter(
                      child: _Banner(
                        icon: Icons.alarm_off_rounded,
                        title: 'Allow exact alarms',
                        message:
                            'Without this permission Android may delay the '
                            'midnight change by up to an hour.',
                        actionLabel: 'Allow',
                        onAction: controller.openExactAlarmSettings,
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: _RotationCard(controller: controller),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: _TargetCard(controller: controller),
                    ),
                  ),
                  if (controller.statusMessage != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                        child: Text(
                          controller.statusMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Wallpaper folder',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${wallpapers.length} '
                            '${wallpapers.length == 1 ? 'image' : 'images'}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (wallpapers.isEmpty)
                    const SliverToBoxAdapter(child: _EmptyState())
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                      sliver: SliverGrid.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 160,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.62,
                            ),
                        itemCount: wallpapers.length,
                        itemBuilder: (BuildContext context, int index) {
                          return _WallpaperTile(
                            asset: wallpapers[index],
                            index: index,
                            selected: controller.activeIndex == index,
                            onTap: () => controller.applyNow(index),
                          );
                        },
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                      child: Text(
                        'Tap any image to apply it right away. These images '
                        'ship with the app and rotate automatically each '
                        'night.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.controller});

  final WallpaperController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final asset = controller.previewWallpaper;
    final active = controller.activeWallpaper;
    final next = controller.nextChangeAt;

    final String caption;
    if (next != null && controller.rotationEnabled) {
      caption =
          'Next change ${formatDateTime(next)} · in ${formatCountdown(next)}';
    } else if (active != null) {
      caption =
          'Applied ${formatDateTime(controller.lastChangeAt ?? DateTime.now())}';
    } else {
      caption = 'Tap an image below to set your first wallpaper';
    }

    return SizedBox(
      height: 360,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (asset != null)
              Image.asset(asset, fit: BoxFit.cover)
            else
              ColoredBox(color: theme.colorScheme.surfaceContainerHighest),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0x00000000), Color(0xD9000000)],
                  stops: <double>[0.45, 1],
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      if (controller.rotationEnabled)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Icon(
                            Icons.nightlight_round,
                            size: 18,
                            color: Colors.white70,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          active == null
                              ? 'No wallpaper applied yet'
                              : WallpaperCatalog.displayName(active),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    caption,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RotationCard extends StatelessWidget {
  const _RotationCard({required this.controller});

  final WallpaperController controller;

  @override
  Widget build(BuildContext context) {
    final count = controller.wallpapers.length;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile.adaptive(
        value: controller.rotationEnabled,
        onChanged: count == 0 ? null : controller.setRotation,
        secondary: const Icon(Icons.update_rounded),
        title: const Text('Change wallpaper at midnight'),
        subtitle: Text(
          controller.rotationEnabled
              ? 'Cycling through $count ${count == 1 ? 'image' : 'images'}, '
                    'one per night.'
              : 'Turn on to get a new image every night at 00:00.',
        ),
      ),
    );
  }
}

class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.controller});

  final WallpaperController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lockScreen = controller.lockScreenEnabled;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.wallpaper_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Where to apply',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        lockScreen
                            ? 'The same image covers the home and lock screens.'
                            : 'Only the home screen changes; your lock screen '
                                  'wallpaper is left alone.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('Home only'),
                    icon: Icon(Icons.home_rounded),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('Home + Lock'),
                    icon: Icon(Icons.lock_rounded),
                  ),
                ],
                selected: <bool>{lockScreen},
                onSelectionChanged: (Set<bool> selection) {
                  controller.setLockScreen(selection.first);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: theme.colorScheme.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

class _WallpaperTile extends StatelessWidget {
  const _WallpaperTile({
    required this.asset,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final String asset;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(18);

    return Semantics(
      button: true,
      label: 'Apply ${WallpaperCatalog.displayName(asset)}',
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.asset(asset, fit: BoxFit.cover),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: selected
                        ? theme.colorScheme.primary
                        : Colors.white.withValues(alpha: 0.18),
                    width: selected ? 3 : 1,
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  top: 8,
                  right: 8,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: theme.colorScheme.primary,
                    child: Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.image_not_supported_outlined,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text('No images found', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'This build has no bundled wallpapers. Add images to '
            'assets/wallpapers/ and rebuild the app.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(48),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}
