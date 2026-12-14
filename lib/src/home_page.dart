import 'package:material_ui/material_ui.dart';

import 'formatting.dart';
import 'wallpaper_catalog.dart';
import 'wallpaper_controller.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.controller});

  final WallpaperController controller;

  /// Below this width the phone layout is used; above it there is room for a
  /// preview column beside the gallery (tablets, foldables, landscape phones).
  static const double wideBreakpoint = 700;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            if (constraints.maxWidth >= wideBreakpoint) {
              return _WideHome(
                controller: controller,
                constraints: constraints,
              );
            }
            return _buildCompact(context, constraints);
          },
        );
      },
    );
  }

  Widget _buildCompact(BuildContext context, BoxConstraints constraints) {
    final wallpapers = controller.wallpapers;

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
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: _IntroText(),
              ),
            ),
            if (controller.isLoading)
              const SliverToBoxAdapter(child: _LoadingCard())
            else ...<Widget>[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _PreviewCard(
                    controller: controller,
                    rotate: constraints.maxWidth > constraints.maxHeight,
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _Banners(controller: controller)),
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
                  child: _StatusLine(
                    message: controller.statusMessage!,
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                  child: _GalleryHeader(count: wallpapers.length),
                ),
              ),
              if (wallpapers.isEmpty)
                const SliverToBoxAdapter(child: _EmptyState())
              else
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: _WallpaperPager(
                      wallpapers: wallpapers,
                      activeIndex: controller.activeIndex,
                      onSelect: controller.applyNow,
                    ),
                  ),
                ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, 40),
                  child: _FooterNote(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tablet / landscape layout: a fixed controls column beside the gallery.
class _WideHome extends StatelessWidget {
  const _WideHome({required this.controller, required this.constraints});

  final WallpaperController controller;
  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wallpapers = controller.wallpapers;
    final shortPane = constraints.maxHeight < 500;
    // Portrait-ish preview, sized so the controls underneath can be reached
    // without scrolling far even in a landscape phone window.
    final previewHeight = (constraints.maxHeight * 0.36)
        .clamp(150.0, 320.0)
        .toDouble();
    // Give the gallery the space it needs: the controls pane shrinks on
    // narrower windows, and the column count is chosen so two rows of tiles
    // plus the header, pager dots and footer fit the pane without scrolling.
    final paneWidth = (constraints.maxWidth * 0.42)
        .clamp(300.0, 380.0)
        .toDouble();
    final galleryWidth = constraints.maxWidth - 48 - paneWidth - 32;
    // Window header and padding, section title, pager dots and footer note.
    const verticalChrome = 230.0;
    final gridBudget = (constraints.maxHeight - verticalChrome).clamp(
      120.0,
      2000.0,
    );
    const spacing = _WallpaperPager.spacing;
    final maxTileHeight = (gridBudget - spacing) / 2;
    final maxTileWidth = maxTileHeight * _WallpaperPager.tileAspectRatio;
    final columns = ((galleryWidth + spacing) / (maxTileWidth + spacing))
        .ceil()
        .clamp(3, 6);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 12, 0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Midnight Wallpaper',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: controller.refresh,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  IconButton(
                    tooltip: 'Alarm settings',
                    onPressed: controller.openExactAlarmSettings,
                    icon: const Icon(Icons.alarm_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          width: paneWidth,
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                if (!shortPane) ...<Widget>[
                                  const _IntroText(),
                                  const SizedBox(height: 16),
                                ],
                                if (controller.isLoading)
                                  const _LoadingCard()
                                else ...<Widget>[
                                  _PreviewCard(
                                    controller: controller,
                                    height: previewHeight,
                                    rotate:
                                        constraints.maxWidth >
                                        constraints.maxHeight,
                                  ),
                                  _Banners(
                                    controller: controller,
                                    margin: const EdgeInsets.only(top: 12),
                                  ),
                                  const SizedBox(height: 12),
                                  _RotationCard(controller: controller),
                                  const SizedBox(height: 12),
                                  _TargetCard(controller: controller),
                                  if (controller.statusMessage != null)
                                    _StatusLine(
                                      message: controller.statusMessage!,
                                      padding: const EdgeInsets.fromLTRB(
                                        4,
                                        12,
                                        4,
                                        0,
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 32),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                _GalleryHeader(count: wallpapers.length),
                                const SizedBox(height: 12),
                                if (wallpapers.isEmpty)
                                  const _EmptyState()
                                else
                                  _WallpaperPager(
                                    wallpapers: wallpapers,
                                    activeIndex: controller.activeIndex,
                                    onSelect: controller.applyNow,
                                    columns: columns,
                                    rows: 2,
                                  ),
                                const SizedBox(height: 16),
                                const _FooterNote(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroText extends StatelessWidget {
  const _IntroText();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      'Every midnight, your home and lock screens pick a new image from the '
      'wallpaper folder below.',
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.4,
      ),
    );
  }
}

class _GalleryHeader extends StatelessWidget {
  const _GalleryHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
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
          '$count ${count == 1 ? 'image' : 'images'}',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.message, required this.padding});

  final String message;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Text(
        message,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _FooterNote extends StatelessWidget {
  const _FooterNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      'Tap any image to apply it right away. These images are built into the '
      'app and rotate automatically each night.',
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.4,
      ),
    );
  }
}

class _Banners extends StatelessWidget {
  const _Banners({
    required this.controller,
    this.margin = const EdgeInsets.fromLTRB(20, 16, 20, 0),
  });

  final WallpaperController controller;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    if (!controller.isNativeAvailable) {
      return _Banner(
        icon: Icons.devices_other_rounded,
        title: 'Preview mode',
        message:
            'Wallpaper changes only work in the Android build. '
            'Everything else is ready to go.',
        margin: margin,
      );
    }
    if (!controller.exactAlarmsAllowed) {
      return _Banner(
        icon: Icons.alarm_off_rounded,
        title: 'Allow exact alarms',
        message:
            'Without this permission Android may delay the midnight change '
            'by up to an hour.',
        actionLabel: 'Allow',
        onAction: controller.openExactAlarmSettings,
        margin: margin,
      );
    }
    return const SizedBox.shrink();
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.controller,
    this.height = 360,
    this.rotate = false,
  });

  final WallpaperController controller;

  /// Compact uses a tall hero card; the wide layout sizes it to the window.
  final double height;

  /// Mirrors `WallpaperApplier`: on a landscape display the portrait image is
  /// turned a quarter turn before it is applied, so the preview is turned too.
  final bool rotate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final asset = controller.previewWallpaper;
    final active = controller.activeWallpaper;
    final next = controller.nextChangeAt;

    final String caption;
    if (next != null && controller.rotationEnabled) {
      caption =
          'Next change: ${formatDateTime(next)} · in ${formatCountdown(next)}';
    } else if (active != null) {
      caption =
          'Applied ${formatDateTime(controller.lastChangeAt ?? DateTime.now())}';
    } else {
      caption = 'Tap an image below to set your first wallpaper';
    }

    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (asset != null)
              rotate
                  ? RotatedBox(
                      quarterTurns: 1,
                      child: Image.asset(asset, fit: BoxFit.cover),
                    )
                  : Image.asset(asset, fit: BoxFit.cover)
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
              ? 'Cycling through $count ${count == 1 ? 'image' : 'images'}'
              : 'Turn on to get a new background image every night at 00:00.',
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
                        'Apply to',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        lockScreen
                            ? 'The same image applies to both the home and lock screens.'
                            : 'Only the home screen changes; your lock screen '
                                  'wallpaper stays the same.',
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
    this.margin = const EdgeInsets.fromLTRB(20, 16, 20, 0),
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: margin,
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

/// Shows the folder six at a time; swipe sideways for the next six.
class _WallpaperPager extends StatefulWidget {
  const _WallpaperPager({
    required this.wallpapers,
    required this.activeIndex,
    required this.onSelect,
    this.columns = 3,
    this.rows = 2,
  });

  /// Six tiles per page on phones, more on the wider gallery pane.
  final int columns;
  final int rows;

  int get perPage => columns * rows;

  static const double spacing = 12;

  /// Roughly the aspect ratio of the bundled 1080x2340 images.
  static const double tileAspectRatio = 0.62;

  final List<String> wallpapers;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  State<_WallpaperPager> createState() => _WallpaperPagerState();
}

class _WallpaperPagerState extends State<_WallpaperPager> {
  late final PageController _controller;
  late int _page;

  int get _pageCount =>
      (widget.wallpapers.length / widget.perPage).ceil().clamp(1, 9999);

  int get _activePage =>
      widget.activeIndex < 0 ? 0 : widget.activeIndex ~/ widget.perPage;

  int _clampPage(int page) => page.clamp(0, _pageCount - 1);

  @override
  void initState() {
    super.initState();
    _page = _clampPage(_activePage);
    _controller = PageController(initialPage: _page);
  }

  @override
  void didUpdateWidget(_WallpaperPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow the active wallpaper only when it actually changed (for example
    // after the midnight rotation), never while the user is browsing another
    // page.
    if (oldWidget.activeIndex == widget.activeIndex) {
      return;
    }
    final page = _clampPage(_activePage);
    if (page == _page) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final columns = widget.columns;
        final rows = widget.rows;
        const spacing = _WallpaperPager.spacing;
        final tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        final tileHeight = tileWidth / _WallpaperPager.tileAspectRatio;
        final pageHeight = tileHeight * rows + spacing * (rows - 1);

        return Column(
          children: <Widget>[
            SizedBox(
              height: pageHeight,
              child: PageView.builder(
                controller: _controller,
                itemCount: _pageCount,
                onPageChanged: (int page) => setState(() => _page = page),
                itemBuilder: (BuildContext context, int page) {
                  return _WallpaperPage(
                    wallpapers: widget.wallpapers,
                    startIndex: page * widget.perPage,
                    activeIndex: widget.activeIndex,
                    columns: columns,
                    rows: rows,
                    onSelect: widget.onSelect,
                  );
                },
              ),
            ),
            if (_pageCount > 1) ...<Widget>[
              const SizedBox(height: 14),
              _PageIndicator(current: _page, count: _pageCount),
            ],
          ],
        );
      },
    );
  }
}

/// One page of the pager: a [rows] by [columns] grid of tiles.
class _WallpaperPage extends StatelessWidget {
  const _WallpaperPage({
    required this.wallpapers,
    required this.startIndex,
    required this.activeIndex,
    required this.columns,
    required this.rows,
    required this.onSelect,
  });

  final List<String> wallpapers;
  final int startIndex;
  final int activeIndex;
  final int columns;
  final int rows;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (int row = 0; row < rows; row++) ...<Widget>[
          if (row > 0) const SizedBox(height: _WallpaperPager.spacing),
          Expanded(
            child: Row(
              children: <Widget>[
                for (int column = 0; column < columns; column++) ...<Widget>[
                  if (column > 0)
                    const SizedBox(width: _WallpaperPager.spacing),
                  Expanded(
                    child: _buildSlot(startIndex + row * columns + column),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSlot(int index) {
    if (index >= wallpapers.length) {
      return const SizedBox.shrink();
    }
    return _WallpaperTile(
      asset: wallpapers[index],
      index: index,
      selected: activeIndex == index,
      onTap: () => onSelect(index),
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.current, required this.count});

  final int current;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'Page ${current + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          for (int i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 6,
              width: i == current ? 18 : 6,
              decoration: BoxDecoration(
                color: i == current
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          const SizedBox(width: 10),
          Text(
            '${current + 1}/$count',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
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
      label: 'Use ${WallpaperCatalog.displayName(asset)} as wallpaper',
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
