import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'analytics_service.dart';
import 'device_profile.dart';
import 'download_store.dart';
import 'favorites_store.dart';
import 'model_page.dart';
import 'models.dart';
import 'playback_launcher.dart';
import 'playback_progress.dart';
import 'request_cache.dart';
import 'services/remote_config_service.dart';
import 'save_video_to_photos.dart';
import 'touch.dart';
import 'video_repository.dart';
import 'widgets/app_button.dart';
import 'widgets/dialogs.dart';
import 'widgets/expandable_text.dart';
import 'widgets/model_avatar.dart';
import 'widgets/state_views.dart';
import 'widgets/video_artwork.dart';
import 'widgets/tv_controls.dart';
import 'widgets/video_grid.dart';
import 'widgets/video_meta.dart';

class VideoDetailsPage extends StatefulWidget {
  const VideoDetailsPage({super.key, required this.video, this.queue});

  final Video video;

  final List<Video>? queue;

  @override
  State<VideoDetailsPage> createState() => _VideoDetailsPageState();
}

class _VideoDetailsPageState extends State<VideoDetailsPage> {
  final GlobalKey<PopupMenuButtonState<String>> _downloadMenuKey =
      GlobalKey<PopupMenuButtonState<String>>();
  static const Duration _detailsLoadLimit = Duration(seconds: 18);
  static const Duration _refreshIndicatorLimit = Duration(seconds: 8);
  late Future<List<Video>> _relatedFuture;
  late Future<List<ModelRef>> _modelsFuture;
  List<ModelRef> _models = const <ModelRef>[];
  Object? _modelsError;
  bool _modelsLoading = true;
  final ScrollController _scroll = ScrollController();
  final GlobalKey _headerKey = GlobalKey();

  final ValueNotifier<bool> _overHeader = ValueNotifier<bool>(true);

  double _headerLimit = 200;
  bool _preparing = false;
  bool _refreshing = false;
  final ValueNotifier<bool> _shareCopied = ValueNotifier<bool>(false);
  Timer? _shareResetTimer;
  String? _playError;

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.trackVideoDetailsOpen(widget.video.id);
    _relatedFuture = _loadRelated();
    _modelsFuture = _loadModels();
    _watchModels(_modelsFuture);
    _scroll.addListener(() {
      final over = !_scroll.hasClients || _scroll.offset < _headerLimit;
      if (over != _overHeader.value) _overHeader.value = over;
    });
  }

  @override
  void dispose() {
    _shareResetTimer?.cancel();
    _shareCopied.dispose();
    _scroll.dispose();
    _overHeader.dispose();
    super.dispose();
  }

  String get _sourceScopedVideoKey {
    final pageUrl = widget.video.pageUrl;
    final host = pageUrl == null
        ? null
        : Uri.tryParse(pageUrl)?.host.toLowerCase();
    final source = host == null || host.isEmpty
        ? videoRepository.source.name
        : host;
    return '$source|${widget.video.id}';
  }

  Future<List<Video>> _loadRelated({
    bool force = false,
    bool fresh = false,
  }) =>
      relatedCache
          .fetch(
            'related|$_sourceScopedVideoKey',
            () => videoRepository.getRelated(
              widget.video,
              fresh: fresh,
            ),
            force: force,
          )
          .timeout(_detailsLoadLimit);

  Future<List<ModelRef>> _loadModels({
    bool force = false,
    bool fresh = false,
  }) =>
      modelsCache
          .fetch(
            'models|$_sourceScopedVideoKey',
            () => videoRepository.getVideoModels(
              widget.video,
              fresh: fresh,
            ),
            force: force,
          )
          .timeout(_detailsLoadLimit);

  void _watchModels(Future<List<ModelRef>> request) {
    request.then<void>(
      (models) {
        if (!mounted || !identical(request, _modelsFuture)) return;
        setState(() {
          if (models.isNotEmpty || _models.isEmpty) {
            _models = models;
          }
          _modelsError = null;
          _modelsLoading = false;
        });
      },
      onError: (Object error) {
        if (!mounted || !identical(request, _modelsFuture)) return;
        if (_models.isNotEmpty) return;
        setState(() {
          _modelsError = error;
          _modelsLoading = false;
        });
      },
    );
  }

  void _openModel(ModelRef model) {
    Navigator.of(context).push<void>(
      adaptivePageRoute<void>(context, builder: (_) => ModelPage(model: model)),
    );
  }

  void _reloadRelated() {
    if (!mounted) return;
    setState(() => _relatedFuture = _loadRelated(force: true, fresh: true));
  }

  void _reloadModels() {
    if (!mounted) return;
    final request = _loadModels(force: true, fresh: true);
    setState(() {
      _modelsFuture = request;
      _modelsError = null;
      _modelsLoading = true;
    });
    _watchModels(request);
  }

  Future<void> _refreshDetails() async {
    if (_refreshing) return;
    Haptics.play(Haptic.light);
    _refreshing = true;

    final related = _loadRelated(force: true, fresh: true);
    if (mounted) {
      setState(() {
        _relatedFuture = related;
      });
    }

    var failed = false;
    var tookTooLong = false;

    Future<void> settleRelated() async {
      try {
        await related;
      } catch (_) {
        failed = true;
      }
    }

    try {
      await settleRelated().timeout(
        _refreshIndicatorLimit,
        onTimeout: () {
          tookTooLong = true;
        },
      );
    } finally {
      _refreshing = false;
    }

    if (!mounted) return;
    if (failed) {
      showToast(
        context,
        'Couldn’t refresh. Check your connection and try again.',
      );
    } else if (tookTooLong) {
      showToast(
        context,
        'Refresh is taking longer. Results will update when ready.',
      );
    } else {
      Haptics.play(Haptic.selection);
    }
  }

  Future<void> _play({bool fromStart = false}) async {
    if (_preparing) return;
    final progress = PlaybackProgress.instance;
    final startAt = fromStart ? null : progress.resumePosition(widget.video.id);
    if (fromStart) progress.clear(widget.video.id);

    setState(() {
      _preparing = true;
      _playError = null;
    });
    final error = await launchPlayer(
      context,
      widget.video,
      startAt: startAt,
      queue: widget.queue,
    );
    if (!mounted) return;
    setState(() {
      _preparing = false;
      _playError = error;
    });
  }

  void _toggleFavorite() {
    if (!RemoteConfigService.instance.isFeatureEnabled('favorites')) {
      return;
    }
    final nowFavorite = FavoritesStore.instance.toggle(widget.video);
    Haptics.play(nowFavorite ? Haptic.medium : Haptic.light);
  }

  /// Remote keys on TV (fix TV-6): Bookmark toggles the favorite,
  /// Menu opens an info dialog, Channel Up/Down steps through the
  /// queue this page was opened with — the same mapping as the
  /// Player and Reels (fix 5.6).
  KeyEventResult _onDetailsRemoteKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.browserFavorites) {
      _toggleFavorite();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.contextMenu) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(widget.video.title),
          content: Text(<String>[
            if (widget.video.duration.isNotEmpty) 'Duration: ${widget.video.duration}',
            if (widget.video.views.isNotEmpty) 'Views: ${widget.video.views}',
            if (widget.video.date.isNotEmpty) 'Date: ${widget.video.date}',
          ].join('\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.channelUp ||
        key == LogicalKeyboardKey.channelDown) {
      final queue = widget.queue ?? const <Video>[];
      final index = queue.indexWhere((v) => v.id == widget.video.id);
      if (index >= 0) {
        final next = key == LogicalKeyboardKey.channelUp
            ? (index + 1 < queue.length ? queue[index + 1] : null)
            : (index - 1 >= 0 ? queue[index - 1] : null);
        if (next != null) _openRelated(next, queue);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _openRelated(Video video, List<Video> related) {
    Navigator.of(context).pushReplacement<void, void>(
      adaptivePageRoute<void>(
        context,
        builder: (_) => VideoDetailsPage(video: video, queue: related),
      ),
    );
  }

  String _formatResume(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final margin = context.hMargin;
    _headerLimit = _headerHeight(MediaQuery.sizeOf(context)) - context.safe.top;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final render = _headerKey.currentContext?.findRenderObject();
      if (render is RenderBox && render.hasSize) {
        final measured = render.size.height - context.safe.top;
        if ((measured - _headerLimit).abs() > 1) {
          _headerLimit = measured;
          final over = !_scroll.hasClients || _scroll.offset < _headerLimit;
          if (_overHeader.value != over) _overHeader.value = over;
        }
      }
    });
    final darkMode = AppColors.palette.brightness == Brightness.dark;
    if (DeviceProfile.isTelevision) return _buildTvDetails(context);
    return ValueListenableBuilder<bool>(
      valueListenable: _overHeader,
      builder: (context, overHeader, child) =>
          AnnotatedRegion<SystemUiOverlayStyle>(
        value: darkMode || overHeader
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: child!,
      ),
      child: Focus(
        autofocus: true,
        onKeyEvent: _onDetailsRemoteKey,
        child: Scaffold(
        backgroundColor: AppColors.background,
        body: ColoredBox(
          color: AppColors.background,
          child: RefreshIndicator(
            onRefresh: _refreshDetails,
            color: AppColors.accentForeground,
            backgroundColor: AppColors.surface,
            edgeOffset: context.safe.top + Gaps.sm,
            displacement: 44,
            child: CustomScrollView(
              key: PageStorageKey<String>('video-details-${widget.video.id}'),
              controller: _scroll,
              physics: nativeScrollPhysics(context, alwaysScrollable: true),
              scrollCacheExtent: ScrollCacheExtent.pixels(
                MediaQuery.sizeOf(context).height * 0.7,
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: _DetailsHeroStretch(
                    controller: _scroll,
                    child: _buildHeader(margin),
                  ),
                ),
                if (_models.isNotEmpty ||
                    _modelsError != null ||
                    _modelsLoading)
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _PinnedModelsDelegate(
                      extent: _modelsHeaderExtent(context),
                      margin: margin,
                      models: _models,
                      loading: _modelsLoading,
                      error: _modelsError,
                      onRetry: _reloadModels,
                      onOpen: _openModel,
                    ),
                  ),
                SliverToBoxAdapter(child: _buildRelatedTitle(margin)),
                _buildRelated(margin),
                SliverToBoxAdapter(
                  child: SizedBox(height: Gaps.xl + context.safe.bottom),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  /// Television details (Phase 6): large artwork left, actions and
  /// metadata right, related videos as a remote-navigable row below.
  /// All actions reuse the exact same handlers as the phone layout.
  Widget _buildTvDetails(BuildContext context) {
    final video = widget.video;
    final resume = PlaybackProgress.instance.resumePosition(video.id);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Focus(
        autofocus: true,
        onKeyEvent: _onDetailsRemoteKey,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(48, 36, 48, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(Radii.sheet),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: VideoArtwork(
                            video: video,
                            showLabel: false,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            video.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.display,
                          ),
                          const SizedBox(height: 14),
                          VideoMetaLine(
                            video: video,
                            style: const TextStyle(
                              color: OnDark.textSecondary,
                              fontSize: 15,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                            ),
                            showDuration: true,
                            showDate: true,
                            fallbackToCategory: false,
                          ),
                          const SizedBox(height: 26),
                          _buildHeaderActions(resume),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text('Related videos', style: AppText.headline),
              const SizedBox(height: 14),
              Expanded(
                flex: 3,
                child: FutureBuilder<List<Video>>(
                  future: _relatedFuture,
                  builder: (context, snapshot) {
                    final related = snapshot.data ?? const <Video>[];
                    if (related.isEmpty) {
                      return const Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          'No related videos yet.',
                          style: TextStyle(color: Colors.white60, fontSize: 15),
                        ),
                      );
                    }
                    return ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: related.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: Gaps.lg),
                      itemBuilder: (context, index) {
                        final item = related[index];
                        return TvVideoCard(
                          video: item,
                          width: 300,
                          onPressed: () => _openRelated(item, related),
                          onBookmark: () => FavoritesStore.instance.toggle(item),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(double margin) {
    final video = widget.video;
    final windowsDesktop = defaultTargetPlatform == TargetPlatform.windows;
    final resume = PlaybackProgress.instance.resumePosition(video.id);

    final meta = VideoMetaLine(
      video: video,
      style: const TextStyle(
        color: OnDark.textSecondary,
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.w500,
      ),
      showDuration: true,
      showDate: true,
      fallbackToCategory: false,
    );

    return ConstrainedBox(
      key: _headerKey,
      constraints: BoxConstraints(
        minHeight: _headerHeight(MediaQuery.sizeOf(context)),
      ),
      child: ClipRRect(
        borderRadius:
            BorderRadius.circular(windowsDesktop ? 0 : Radii.hero),
        child: Stack(
          alignment: Alignment.bottomLeft,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (windowsDesktop) ...[
                      VideoArtwork(
                        video: video,
                        showLabel: false,
                        fit: BoxFit.cover,
                      ),
                      const ColoredBox(color: Color(0x66000000)),
                    ] else ...[
                      ColoredBox(color: AppColors.surfaceHigh),
                      ImageFiltered(
                        imageFilter: ui.ImageFilter.blur(
                          sigmaX: 30,
                          sigmaY: 30,
                        ),
                        child: VideoArtwork(
                          video: video,
                          showLabel: false,
                          fit: BoxFit.cover,
                        ),
                      ),
                      ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.transparent,
                            Colors.black,
                            Colors.black,
                            Colors.transparent,
                          ],
                          stops: [0.0, 0.075, 0.925, 1.0],
                        ).createShader(bounds),
                        child: ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black,
                              Colors.black,
                              Colors.transparent,
                            ],
                            stops: [0.0, 0.44, 1.0],
                          ).createShader(bounds),
                          child: VideoArtwork(
                            video: video,
                            showLabel: false,
                            fit: BoxFit.cover,
                            transparentBackground: true,
                          ),
                        ),
                      ),
                    ],
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.30, 0.64, 1.0],
                          colors: [
                            Color(0x300C1020),
                            Color(0x180C1020),
                            Color(0x650C1020),
                            Color(0xE80C1020),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                margin,
                context.safe.top + Gaps.sm + kMinTapSize + Gaps.md,
                margin,
                Gaps.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (video.category.isNotEmpty)
                    Text(
                      video.category.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: darkText.overline.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  const SizedBox(height: 6),
                  ExpandableText(
                    video.title,
                    collapsedLines: 2,
                    style: darkText.display.copyWith(
                      fontSize: 23,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      height: 1.12,
                      shadows: const [
                        Shadow(color: Color(0x66000000), blurRadius: 12),
                      ],
                    ),
                  ),
                  if (meta.hasContent) ...[
                    const SizedBox(height: Gaps.sm),
                    meta,
                  ],
                  if (video.description.isNotEmpty) ...[
                    const SizedBox(height: Gaps.sm),
                    Text(
                      video.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: OnDark.textSecondary,
                        fontSize: 13,
                        height: 1.42,
                      ),
                    ),
                  ],
                  const SizedBox(height: Gaps.md),
                  _buildHeaderActions(resume),
                  if (_playError != null) ...[
                    const SizedBox(height: Gaps.sm),
                    Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 20,
                          color: AppColors.errorColor,
                        ),
                        const SizedBox(width: Gaps.sm),
                        Flexible(
                          child: Text(
                            _playError!,
                            style: const TextStyle(
                              color: AppColors.errorColor,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              left: margin,
              top: context.safe.top + Gaps.sm,
              child: const PageBackButton(),
            ),
          ],
        ),
      ),
    );
  }

  String? get _shareLink {
    final uri = Uri.tryParse(widget.video.pageUrl?.trim() ?? '');
    final valid = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
    return valid ? uri.toString() : null;
  }

  Future<void> _copyLink() async {
    final link = _shareLink;
    if (link == null) return;
    try {
      await Clipboard.setData(ClipboardData(text: link));
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
    if (!mounted) return;
    Haptics.play(Haptic.light);
    _shareResetTimer?.cancel();
    _shareCopied.value = true;
    _shareResetTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) _shareCopied.value = false;
    });
  }

  Widget _buildHeaderActions(Duration? resume) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final actionCount = _shareLink == null ? 2 : 3;
        final actionGaps = Gaps.xs * (actionCount - 1);
        final actionWidth = (constraints.maxWidth - actionGaps) / actionCount;
        final requiredLabelWidth = math.max(
          appButtonRequiredWidth(context, label: 'Favorited'),
          appButtonRequiredWidth(context, label: 'Download'),
        );
        final compact = actionWidth < requiredLabelWidth;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: resume == null
                        ? 'Play'
                        : 'Resume ${_formatResume(resume)}',
                    icon: Icons.play_arrow_rounded,
                    loading: _preparing,
                    expand: true,
                    onPressed: _play,
                  ),
                ),
                if (resume != null) ...[
                  const SizedBox(width: Gaps.sm),
                  Expanded(
                    child: AppButton(
                      label: 'Start over',
                      icon: Icons.replay_rounded,
                      style: AppButtonStyle.secondary,
                      onDark: true,
                      expand: true,
                      onPressed: () => _play(fromStart: true),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: Gaps.sm),
            Row(
              children: [
                Expanded(child: _buildFavoriteButton(compact: compact)),
                const SizedBox(width: Gaps.xs),
                Expanded(child: _buildDownloadButton(compact: compact)),
                if (_shareLink != null) ...[
                  const SizedBox(width: Gaps.xs),
                  Expanded(child: _buildShareButton(compact: compact)),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildShareButton({required bool compact}) {
    return ValueListenableBuilder<bool>(
      valueListenable: _shareCopied,
      builder: (context, copied, _) => Semantics(
        button: true,
        label: copied ? 'Video link copied' : 'Copy video link',
        child: SizedBox(
          height: 46,
          width: double.infinity,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _copyLink,
              borderRadius: BorderRadius.circular(Radii.button),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 22,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      reverseDuration: const Duration(milliseconds: 180),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) =>
                          RotationTransition(
                        turns: Tween<double>(begin: -0.12, end: 0)
                            .animate(animation),
                        child: ScaleTransition(scale: animation, child: child),
                      ),
                      child: copied
                          ? const Icon(
                              Icons.check_rounded,
                              key: ValueKey<String>('copied'),
                              size: 20,
                              color: AppColors.success,
                            )
                          : const Icon(
                              Icons.ios_share_rounded,
                              key: ValueKey<String>('share'),
                              size: 20,
                              color: Colors.white,
                            ),
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 6),
                    Text(
                      'Share',
                      maxLines: 1,
                      softWrap: false,
                      style: AppText.label.copyWith(color: Colors.white),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFavoriteButton({required bool compact}) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        FavoritesStore.instance,
        RemoteConfigService.instance,
      ]),
      builder: (context, _) {
        final active = FavoritesStore.instance.isFavorite(widget.video.id);
        return AppButton(
          label: compact ? '' : (active ? 'Favorited' : 'Favorite'),
          semanticLabel: active ? 'Favorited' : 'Favorite',
          icon: active ? Icons.star_rounded : Icons.star_border_rounded,
          iconColor: active ? AppColors.star : null,
          style: AppButtonStyle.tertiary,
          onDark: true,
          expand: true,
          singleLine: true,
          onPressed: _toggleFavorite,
        );
      },
    );
  }

  Widget _buildDownloadButton({required bool compact}) {
    return ListenableBuilder(
      listenable: DownloadStore.instance,
      builder: (context, _) {
        final store = DownloadStore.instance;
        final id = widget.video.id;
        final item = store.item(id);

        if (item == null) {
          return AppButton(
            label: compact ? '' : 'Download',
            semanticLabel: 'Download',
            icon: Icons.download_rounded,
            style: AppButtonStyle.tertiary,
            onDark: true,
            expand: true,
            singleLine: true,
            onPressed: () {
              store.enqueue(widget.video);
              showToast(context, 'Download started', aboveBar: false);
            },
          );
        }

        if (item.status == DownloadStatus.done) {
          return PopupMenuButton<String>(
            key: _downloadMenuKey,
            tooltip: 'Download options',
            onSelected: (action) async {
              if (action == 'photos') {
                await saveVideoToPhotos(context, id, aboveBar: false);
              } else if (action == 'delete') {
                final ok = await confirmDialog(
                  context,
                  title: 'Delete this download?',
                  message: 'The video will be removed from your phone.',
                  confirmLabel: 'Delete',
                );
                if (ok) await store.remove(id);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'photos',
                child: Text('Save to Photos'),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('Delete download'),
              ),
            ],
            // Fix 23: the visible button itself opens the menu and is
            // reachable by semantics, keyboard and remote — no more
            // ExcludeSemantics/IgnorePointer dummy.
            child: Builder(
              builder: (buttonContext) => AppButton(
                label: compact ? '' : 'Saved',
                semanticLabel: 'Download options',
                icon: Icons.download_done_rounded,
                iconColor: AppColors.accent,
                style: AppButtonStyle.tertiary,
                onDark: true,
                expand: true,
                singleLine: true,
                onPressed: () {
                  final state = _downloadMenuKey.currentState;
                  if (state != null) {
                    state.showButtonMenu();
                  }
                },
              ),
            ),
          );
        }

        return ValueListenableBuilder<int>(
          valueListenable: item.bytes,
          builder: (context, _, __) {
            final fraction = item.progress;
            final percent =
                fraction == null ? '' : ' ${(fraction * 100).round()}%';
            switch (item.status) {
              case DownloadStatus.downloading:
                return AppButton(
                  label: fraction == null ? '' : '${(fraction * 100).round()}%',
                  semanticLabel: fraction == null
                      ? 'Downloading'
                      : 'Downloading ${(fraction * 100).round()} percent',
                  icon: Icons.pause_rounded,
                  style: AppButtonStyle.tertiary,
                  onDark: true,
                  expand: true,
                  singleLine: true,
                  onPressed: () => store.pause(id),
                );
              case DownloadStatus.queued:
                return AppButton(
                  label: compact ? '' : 'Waiting',
                  semanticLabel: 'Download waiting',
                  icon: Icons.pause_rounded,
                  style: AppButtonStyle.tertiary,
                  onDark: true,
                  expand: true,
                  singleLine: true,
                  onPressed: () => store.pause(id),
                );
              case DownloadStatus.paused:
              case DownloadStatus.failed:
              case DownloadStatus.done:
                return AppButton(
                  label: compact
                      ? (fraction == null ? '' : '${(fraction * 100).round()}%')
                      : (item.hasPartial ? 'Resume' : 'Retry'),
                  semanticLabel: item.hasPartial
                      ? 'Resume download$percent'
                      : 'Retry download',
                  icon: Icons.play_arrow_rounded,
                  style: AppButtonStyle.tertiary,
                  onDark: true,
                  expand: true,
                  singleLine: true,
                  onPressed: () => store.resume(id),
                );
            }
          },
        );
      },
    );
  }

  double _headerHeight(Size size) =>
      (size.width * 0.58 + 112).clamp(320.0, 400.0).toDouble();

  double _modelsHeaderExtent(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final chipHeight = math.max(36.0, 28 * scale + 8);
    final labelHeight = 13 * scale * 1.2;
    final safePinned = context.safe.top + chipHeight + 10;
    final unpinned = labelHeight + 5 + chipHeight + 14;
    return math.max(78.0, math.max(safePinned, unpinned));
  }

  Widget _buildRelatedTitle(double margin) {
    return FutureBuilder<List<Video>>(
      future: _relatedFuture,
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState != ConnectionState.done;
        if (!waiting &&
            !snapshot.hasError &&
            (snapshot.data ?? const []).isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: EdgeInsets.fromLTRB(margin, Gaps.md, margin, Gaps.md),
          child: Text('More like this', style: AppText.headline),
        );
      },
    );
  }

  Widget _buildRelated(double margin) {
    final padding = EdgeInsets.symmetric(horizontal: margin);
    return FutureBuilder<List<Video>>(
      future: _relatedFuture,
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState != ConnectionState.done;
        final related = snapshot.data ?? const <Video>[];

        final Widget content;
        if (snapshot.hasError) {
          content = SliverToBoxAdapter(
            key: const ValueKey<String>('error'),
            child: Padding(
              padding: padding,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Couldn\u2019t load related videos.',
                      style: AppText.body,
                    ),
                  ),
                  AppButton(
                    label: 'Retry',
                    icon: Icons.refresh_rounded,
                    style: AppButtonStyle.secondary,
                    onPressed: _reloadRelated,
                  ),
                ],
              ),
            ),
          );
        } else if (waiting) {
          content = SliverSkeletonGrid(
            key: const ValueKey<String>('loading'),
            count: 4,
            padding: padding,
          );
        } else {
          content = SliverVideoGrid(
            key: const ValueKey<String>('items'),
            videos: related,
            padding: padding,
            onOpen: (video) => _openRelated(video, related),
          );
        }

        return content;
      },
    );
  }
}

class _DetailsHeroStretch extends StatelessWidget {
  const _DetailsHeroStretch({
    required this.controller,
    required this.child,
  });

  final ScrollController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      child: RepaintBoundary(child: child),
      builder: (context, child) {
        final pulled = controller.hasClients
            ? (-controller.position.pixels).clamp(0.0, 120.0).toDouble()
            : 0.0;
        final scale = 1.0 + pulled / 2400.0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (pulled > 0)
              const Positioned(
                left: 0,
                right: 0,
                top: -400,
                height: 440,
                child: ColoredBox(color: OnDark.background),
              ),
            Transform.scale(
              scale: scale,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
          ],
        );
      },
    );
  }
}

class _PinnedModelsDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedModelsDelegate({
    required this.extent,
    required this.margin,
    required this.models,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpen,
  });

  final double extent;
  final double margin;
  final List<ModelRef> models;
  final bool loading;
  final Object? error;
  final VoidCallback onRetry;
  final ValueChanged<ModelRef> onOpen;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final pinned = shrinkOffset > 0 || overlapsContent;
    final topInset = pinned ? MediaQuery.paddingOf(context).top : 0.0;
    final hasModels = models.isNotEmpty;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final chipHeight = math.max(36.0, 28 * textScale + 8);

    return Material(
      color: AppColors.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: AppColors.outline.withValues(alpha: 0.55),
              width: 0.7,
            ),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            margin,
            pinned ? topInset : 7,
            margin,
            pinned ? 5 : 7,
          ),
          child: hasModels
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!pinned) ...[
                      Text(
                        models.length == 1 ? 'MODEL' : 'MODELS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.label.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 5),
                    ],
                    SizedBox(
                      height: chipHeight,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: models.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(width: Gaps.sm),
                        itemBuilder: (context, index) {
                          final model = models[index];
                          return _ModelChip(
                            key: ValueKey<String>('${model.url}|${model.name}'),
                            name: model.name,
                            imageUrl: model.imageUrl,
                            pageUrl: model.url,
                            onPressed: () => onOpen(model),
                          );
                        },
                      ),
                    ),
                  ],
                )
              : loading
                  ? Row(
                      children: [
                        Text(
                          'MODELS',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          width: math.min(22, chipHeight * 0.45),
                          height: math.min(22, chipHeight * 0.45),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.accentForeground,
                          ),
                        ),
                      ],
                    )
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Couldn’t load model information.',
                              style: AppText.body,
                            ),
                          ),
                          AppButton(
                            label: 'Retry',
                            icon: Icons.refresh_rounded,
                            style: AppButtonStyle.secondary,
                            onPressed: onRetry,
                          ),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedModelsDelegate oldDelegate) =>
      extent != oldDelegate.extent ||
      margin != oldDelegate.margin ||
      !identical(models, oldDelegate.models) ||
      loading != oldDelegate.loading ||
      error != oldDelegate.error;
}

class _ModelChip extends StatelessWidget {
  const _ModelChip({
    super.key,
    required this.name,
    required this.imageUrl,
    required this.pageUrl,
    required this.onPressed,
  });

  final String name;
  final String? imageUrl;
  final String pageUrl;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final chipHeight = math.max(36.0, 28 * textScale + 8);
    final avatarSize = math.min(40.0, 25 * textScale);
    return Pressable(
      semanticLabel: 'Model $name',
      haptic: Haptic.selection,
      pressedScale: 0.95,
      onTap: onPressed,
      child: Container(
        height: chipHeight,
        padding: const EdgeInsets.only(left: 10, right: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(
            color: AppColors.outline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ModelAvatar(
              name: name,
              imageUrl: imageUrl,
              pageUrl: pageUrl,
              size: avatarSize,
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.label.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
