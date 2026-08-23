import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/song_model.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';
import '../widgets/track_info_sheet.dart';
import '../widgets/song_options_menu.dart';
import 'equalizer_screen.dart';

class NowPlayingScreen extends StatefulWidget {
  final MusicController controller;
  final VoidCallback onBack;
  final void Function(String artistName)? onSelectArtist;
  final void Function(String albumName)? onSelectAlbum;

  const NowPlayingScreen({
    super.key,
    required this.controller,
    required this.onBack,
    this.onSelectArtist,
    this.onSelectAlbum,
  });

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  PageController? _pageController;
  int _lastIndex = -1;
  double _initialY = 0.0;
  bool showLyrics = false;
  String _selectedAudioOutput = 'SPEAKER';
  IconData _selectedAudioIcon = Icons.speaker;
  static const _audioChannel = MethodChannel('com.Vox.player/audio_devices');

  @override
  void initState() {
    super.initState();
    _lastIndex = widget.controller.currentIndex;
    _pageController = PageController(initialPage: _lastIndex, viewportFraction: 0.8);
    _loadActiveAudioDevice();
  }

  Future<void> _loadActiveAudioDevice() async {
    try {
      final String? devName = await _audioChannel.invokeMethod<String>(
        'getActiveAudioDevice',
      );
      if (devName != null && devName.isNotEmpty && mounted) {
        setState(() {
          _selectedAudioOutput = devName;
          if (devName.contains('BUDS') ||
              devName.contains('AIRPODS') ||
              devName.contains('HEADPHONE') ||
              devName.contains('EARBUD')) {
            _selectedAudioIcon = Icons.headphones;
          } else if (devName.contains('BLUETOOTH')) {
            _selectedAudioIcon = Icons.bluetooth_audio;
          } else {
            _selectedAudioIcon = Icons.speaker_phone;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _openSystemConnectedDevicesSettings() async {
    try {
      await _audioChannel.invokeMethod('openConnectedDevicesSettings');
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant NowPlayingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
  }

  int _lastActiveLyricIndex = -1;
  final ScrollController _lyricsScrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    _pageController?.dispose();
    _lyricsScrollController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(d.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(d.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final pal = widget.controller.currentPalette;
        final song = widget.controller.currentSong;
        final queue = widget.controller.queue;
        final currentIndex = widget.controller.currentIndex;

        if (_pageController != null && _pageController!.hasClients && _lastIndex != currentIndex) {
          _lastIndex = currentIndex;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (_pageController!.hasClients && _pageController!.page?.round() != currentIndex) {
              await _pageController!.animateToPage(
                currentIndex,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            }
          });
        }
        
        if (showLyrics && song.lyrics.isEmpty && song.deviceId != null && !widget.controller.isFetchingLyrics) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              widget.controller.fetchLyricsFromInternet(song);
            }
          });
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            widget.onBack();
          },
          child: Scaffold(
          backgroundColor: pal.bg,
          body: SafeArea(
            child: Listener(
              onPointerDown: (event) {
                _initialY = event.position.dy;
              },
              onPointerMove: (event) {
                final bool isAtTop =
                    (!_scrollController.hasClients ||
                        _scrollController.offset <= 0) &&
                    (!_lyricsScrollController.hasClients ||
                        _lyricsScrollController.offset <= 0);
                if (isAtTop && event.position.dy - _initialY > 80) {
                  widget.onBack();
                  _initialY = 99999; // Prevent multiple triggers
                }
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final safeHeight = constraints.maxHeight < 540.0
                      ? 540.0
                      : constraints.maxHeight;

                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: safeHeight,
                        maxHeight: safeHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8.0,
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                VoxIconButton(
                                  icon: Icons.keyboard_arrow_down,
                                  color: Colors.white,
                                  borderColor: pal.dark,
                                  onTap: widget.onBack,
                                ),
                                VoxIconButton(
                                  icon: Icons.equalizer,
                                  color: pal.cyan,
                                  borderColor: pal.dark,
                                  onTap: () =>
                                      _openEqualizerSheet(context, pal),
                                ),
                              ],
                            ),
                            ),
                            const SizedBox(height: 6),

                            Expanded(
                              child: NotificationListener<ScrollEndNotification>(
                                onNotification: (notification) {
                                  if (notification.depth == 0) {
                                    int newIndex = _pageController!.page?.round() ?? _lastIndex;
                                    if (newIndex != widget.controller.currentIndex) {
                                      widget.controller.playSong(queue[newIndex]);
                                    }
                                  }
                                  return false;
                                },
                                child: PageView.builder(
                                  controller: _pageController,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: queue.length,
                                  itemBuilder: (context, index) {
                                  final pageSong = queue[index];
                                  return AnimatedBuilder(
                                    animation: _pageController!,
                                    builder: (context, child) {
                                      double scale = 1.0;
                                      if (_pageController!.position.haveDimensions) {
                                        double pageOffset = _pageController!.page! - index;
                                        scale = 1.1 - (pageOffset.abs() * 0.3);
                                        scale = scale.clamp(0.7, 1.1);
                                      } else {
                                        scale = index == _lastIndex ? 1.1 : 0.8;
                                      }
                                      return Center(
                                        child: Transform.scale(
                                          scale: scale,
                                          child: child,
                                        ),
                                      );
                                    },
                                    child: GestureDetector(
                                      onTap: () => setState(() => showLyrics = !showLyrics),
                                      child: showLyrics
                                          ? _buildLyricsContainer(pageSong, pal)
                                          : _buildVinylTurntable(pageSong, pal),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                            const SizedBox(height: 6),

                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0),
                              child: Column(
                                children: [
                                  Center(
                                    child: Transform(
                                transform: Matrix4.skewX(-0.2),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  color: pal.yellow,
                                  child: Text(
                                    song.title,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 22,
                                      color: pal.dark,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Center(
                              child: GestureDetector(
                                onTap: () {
                                  widget.controller.triggerHapticSelection();
                                  widget.onSelectArtist?.call(song.artist);
                                },
                                behavior: HitTestBehavior.opaque,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                                  child: Text(
                                    song.artist,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: pal.text,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Center(
                              child: GestureDetector(
                                onTap: () {
                                  widget.controller.triggerHapticSelection();
                                  widget.onSelectAlbum?.call(song.album);
                                },
                                behavior: HitTestBehavior.opaque,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                                  child: Text(
                                    song.album,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: pal.text.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),

                            ValueListenableBuilder<PositionData>(
                              valueListenable: widget.controller.positionNotifier,
                              builder: (context, positionData, child) {
                                return Column(
                                  children: [
                                    VoxSlider(
                                      value: positionData.progress,
                                      onChanged: (val) => widget.controller.seekTo(val),
                                      thumbColor: pal.pink,
                                      borderColor: pal.dark,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _formatDuration(positionData.position),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                            color: pal.text,
                                          ),
                                        ),
                                        Text(
                                          _formatDuration(song.duration),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                            color: pal.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 8),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                VoxIconButton(
                                  icon: Icons.shuffle,
                                  color: widget.controller.isShuffle
                                      ? pal.purple
                                      : Colors.white,
                                  iconColor: widget.controller.isShuffle
                                      ? Colors.white
                                      : pal.dark,
                                  borderColor: pal.dark,
                                  size: 46,
                                  onTap: widget.controller.toggleShuffle,
                                ),
                                VoxIconButton(
                                  icon: Icons.skip_previous,
                                  color: pal.cyan,
                                  borderColor: pal.dark,
                                  size: 54,
                                  iconSize: 28,
                                  onTap: widget.controller.prevSong,
                                ),

                                VoxIconButton(
                                  icon: widget.controller.isPlaying
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                  color: widget.controller.isPlaying
                                      ? pal.yellow
                                      : pal.pink,
                                  iconColor: widget.controller.isPlaying
                                      ? pal.dark
                                      : Colors.white,
                                  borderColor: pal.dark,
                                  size: 76,
                                  iconSize: 42,
                                  onTap: widget.controller.togglePlay,
                                ),

                                VoxIconButton(
                                  icon: Icons.skip_next,
                                  color: pal.cyan,
                                  borderColor: pal.dark,
                                  size: 54,
                                  iconSize: 28,
                                  onTap: widget.controller.nextSong,
                                ),
                                VoxIconButton(
                                  icon:
                                      widget.controller.repeatMode ==
                                          RepeatMode.one
                                      ? Icons.repeat_one
                                      : Icons.repeat,
                                  color:
                                      widget.controller.repeatMode !=
                                          RepeatMode.off
                                      ? pal.purple
                                      : Colors.white,
                                  iconColor:
                                      widget.controller.repeatMode !=
                                          RepeatMode.off
                                      ? Colors.white
                                      : pal.dark,
                                  borderColor: pal.dark,
                                  size: 46,
                                  onTap: widget.controller.toggleRepeat,
                                ),
                              ],
                            ),
                            const SizedBox(height: 48),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildStandaloneIcon(
                                      icon: Icons.volume_up,
                                      color: pal.text,
                                      onTap: () =>
                                          _showVolumeSheet(context, pal),
                                    ),
                                    const SizedBox(width: 4),
                                    _buildStandaloneIcon(
                                      icon: Icons.info_outline,
                                      color: pal.text,
                                      onTap: () => showTrackInfoSheet(
                                        context,
                                        song,
                                        pal,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    _buildStandaloneIcon(
                                      icon: Icons.more_vert,
                                      color: pal.text,
                                      onTap: () => showSongOptionsSheet(
                                        context,
                                        song: song,
                                        controller: widget.controller,
                                        pal: pal,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: GestureDetector(
                                    onTap: _openSystemConnectedDevicesSettings,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: pal.yellow,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: pal.text,
                                          width: 2.2,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _selectedAudioIcon,
                                            color: pal.dark,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              _selectedAudioOutput,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 11,
                                                color: pal.dark,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ));
      },
    );
  }

  Widget _buildVinylTurntable(Song song, dynamic pal) {
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: song.coverColor.withValues(alpha: 0.6),
                blurRadius: 30,
                spreadRadius: -5,
                offset: const Offset(0, 15),
              ),
              BoxShadow(
                color: pal.dark.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(4, 4),
              ),
            ],
          ),
          child: VoxCard(
            color: song.coverColor,
            borderColor: pal.dark,
            padding: EdgeInsets.zero,
            borderRadius: 32,
            shadowOffset: Offset.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (song.deviceId != null)
                    CachedArtworkWidget(
                      key: ValueKey('${song.deviceId}_${song.artVersion}'),
                      id: song.deviceId!,
                      width: double.infinity,
                      height: double.infinity,
                      decodeSize: 1000,
                      decodeQuality: 95,
                      nullArtworkWidget: _buildVoxBigCover(song, pal),
                    )
                  else
                    _buildVoxBigCover(song, pal),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.35),
                            Colors.white.withValues(alpha: 0.0),
                            Colors.black.withValues(alpha: 0.0),
                            Colors.black.withValues(alpha: 0.3),
                          ],
                          stops: const [0.0, 0.3, 0.7, 1.0],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVoxBigCover(Song song, dynamic pal) {
    return Container(
      color: song.coverColor,
      child: Center(
        child: Icon(
          widget.controller.isPlaying ? Icons.graphic_eq : Icons.music_note,
          color: pal.text,
          size: 110,
        ),
      ),
    );
  }

  Widget _buildLyricsContainer(Song song, dynamic pal) {
    return ValueListenableBuilder<PositionData>(
      valueListenable: widget.controller.positionNotifier,
      builder: (context, positionData, child) {
        final currentPos = positionData.position;
        final lyrics = song.lyrics;
        final isCurrentSong = song.id == widget.controller.currentSong.id;

        if (isCurrentSong && lyrics.isNotEmpty) {
          int activeIndex = -1;
          for (int i = 0; i < lyrics.length; i++) {
            final isPassed = currentPos >= lyrics[i].time;
        final isNextPassed = i < lyrics.length - 1
            ? currentPos >= lyrics[i + 1].time
            : false;
        if (isPassed && !isNextPassed) {
          activeIndex = i;
          break;
        }
      }

      if (activeIndex != _lastActiveLyricIndex && activeIndex >= 0) {
        _lastActiveLyricIndex = activeIndex;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_lyricsScrollController.hasClients) {
            final targetOffset = activeIndex * 38.5;
            _lyricsScrollController.animateTo(
              targetOffset.clamp(
                0.0,
                _lyricsScrollController.position.maxScrollExtent,
              ),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        });
      }
    }

    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: song.coverColor.withValues(alpha: 0.6),
                blurRadius: 30,
                spreadRadius: -5,
                offset: const Offset(0, 15),
              ),
              BoxShadow(
                color: pal.dark.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(4, 4),
              ),
            ],
          ),
          child: VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            borderRadius: 32,
            shadowOffset: Offset.zero,
            padding: const EdgeInsets.all(16),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: VoxBadge(
                      text: 'LYRICS',
                      color: pal.cyan,
                      borderColor: pal.dark,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => widget.controller.importLrcFile(song),
                    child: Icon(Icons.folder_open, color: pal.text, size: 24),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: lyrics.isEmpty
                    ? Center(
                        child: widget.controller.isFetchingLyrics
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(
                                    color: pal.cyan,
                                    strokeWidth: 3,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'FETCHING LYRICS...',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: pal.dark.withOpacity(0.6),
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lyrics_outlined,
                                    size: 64,
                                    color: pal.dark.withOpacity(0.5),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'NO LYRICS FOUND',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: pal.dark.withOpacity(0.5),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Tap the folder icon above to\nimport an .lrc file manually.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: pal.dark.withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 110),
                        controller: isCurrentSong ? _lyricsScrollController : null,
                        itemCount: lyrics.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 6),
                        itemBuilder: (context, idx) {
                          final line = lyrics[idx];
                          final isPassed = currentPos >= line.time;
                          final isNextPassed = idx < lyrics.length - 1
                              ? currentPos >= lyrics[idx + 1].time
                              : false;
                          final isActive = isCurrentSong && isPassed && !isNextPassed;

                          return GestureDetector(
                            onTap: () {
                              int totalMs = song.duration.inMilliseconds;
                              widget.controller.seekTo(
                                line.time.inMilliseconds / totalMs,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? pal.yellow
                                    : (isPassed ? pal.bg : Colors.transparent),
                                borderRadius: BorderRadius.circular(8),
                                border: isActive
                                    ? Border.all(color: pal.text, width: 1.5)
                                    : null,
                              ),
                              child: Text(
                                line.text,
                                style: TextStyle(
                                  fontSize: isActive ? 14 : 12,
                                  fontWeight: isActive
                                      ? FontWeight.w900
                                      : FontWeight.w600,
                                  color: pal.dark.withOpacity(
                                    isActive ? 1.0 : 0.6,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  },
);
}

  void _openEqualizerSheet(BuildContext context, dynamic pal) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EqualizerScreen(controller: widget.controller),
      ),
    );
  }


  Widget _buildStandaloneIcon({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Icon(icon, color: color, size: 24),
      ),
    );
  }


  void _showVolumeSheet(BuildContext context, dynamic pal) {
    widget.controller.loadSystemVolume();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: pal.bg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                border: Border(
                  top: BorderSide(color: pal.text, width: 4),
                  left: BorderSide(color: pal.text, width: 4),
                  right: BorderSide(color: pal.text, width: 4),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'VOLUME CONTROL',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: pal.text,
                        ),
                      ),
                      VoxBadge(
                        text: '${(widget.controller.volume * 100).round()}%',
                        color: pal.yellow,
                        borderColor: pal.dark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Icon(Icons.volume_mute, color: pal.text, size: 28),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: pal.pink,
                            inactiveTrackColor: Colors.white,
                            thumbColor: pal.yellow,
                            trackHeight: 12,
                          ),
                          child: Slider(
                            value: widget.controller.volume,
                            onChanged: (val) {
                              widget.controller.setVolume(val);
                              setSheetState(() {});
                            },
                          ),
                        ),
                      ),
                      Icon(Icons.volume_up, color: pal.text, size: 28),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
              ),
            );
          },
        );
      },
    );
  }

}


