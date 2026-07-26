import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/song_model.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';
import '../widgets/song_options_menu.dart';
import 'equalizer_screen.dart';

class NowPlayingScreen extends StatefulWidget {
  final MusicController controller;
  final VoidCallback onBack;

  const NowPlayingScreen({
    super.key,
    required this.controller,
    required this.onBack,
  });

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  double _initialY = 0.0;
  late AnimationController _spinController;
  bool showLyrics = false;
  String _selectedAudioOutput = 'SPEAKER';
  IconData _selectedAudioIcon = Icons.speaker;
  static const _audioChannel = MethodChannel('com.Vox.player/audio_devices');

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
    if (widget.controller.isPlaying) {
      _spinController.repeat();
    }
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
    if (widget.controller.isPlaying && !_spinController.isAnimating) {
      _spinController.repeat();
    } else if (!widget.controller.isPlaying && _spinController.isAnimating) {
      _spinController.stop();
    }
  }

  int _lastActiveLyricIndex = -1;
  final ScrollController _lyricsScrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    _lyricsScrollController.dispose();
    _spinController.dispose();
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

        if (widget.controller.isPlaying && !_spinController.isAnimating) {
          _spinController.repeat();
        } else if (!widget.controller.isPlaying &&
            _spinController.isAnimating) {
          _spinController.stop();
        }

        return Scaffold(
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
                          horizontal: 16.0,
                          vertical: 8.0,
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                VoxIconButton(
                                  icon: Icons.keyboard_arrow_down,
                                  color: Colors.white,
                                  borderColor: pal.dark,
                                  onTap: widget.onBack,
                                ),
                                GestureDetector(
                                  onTap: () =>
                                      _showQueueBottomSheet(context, pal),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pal.yellow,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: pal.dark,
                                        width: 3,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: pal.dark,
                                          offset: const Offset(3, 3),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.queue_music,
                                          color: pal.dark,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'QUEUE',
                                          style: GoogleFonts.epilogue(
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 2.0,
                                            fontSize: 13,
                                            color: pal.dark,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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
                            const SizedBox(height: 6),

                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => showLyrics = !showLyrics),
                                child: showLyrics
                                    ? _buildLyricsContainer(song, pal)
                                    : _buildVinylTurntable(song, pal),
                              ),
                            ),
                            const SizedBox(height: 6),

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
                                    style: GoogleFonts.epilogue(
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
                              child: Text(
                                song.artist,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.epilogue(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: pal.text,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Center(
                              child: Text(
                                song.album,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.epilogue(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: pal.text.withValues(alpha: 0.8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),

                            VoxSlider(
                              value: widget.controller.progress,
                              onChanged: (val) => widget.controller.seekTo(val),
                              thumbColor: pal.pink,
                              borderColor: pal.dark,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatDuration(
                                    widget.controller.currentPosition,
                                  ),
                                  style: GoogleFonts.epilogue(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    color: pal.text,
                                  ),
                                ),
                                Text(
                                  _formatDuration(song.duration),
                                  style: GoogleFonts.epilogue(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    color: pal.text,
                                  ),
                                ),
                              ],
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
                                      onTap: () => _showSongInfoSheet(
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
                                              style: GoogleFonts.epilogue(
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
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVinylTurntable(Song song, dynamic pal) {
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: VoxCard(
          color: song.coverColor,
          borderColor: pal.dark,
          padding: EdgeInsets.zero,
          borderRadius: 28,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (song.deviceId != null)
                  CachedArtworkWidget(
                    key: ValueKey('${song.deviceId}_${song.artVersion}'),
                    id: song.deviceId!,
                    width: 400,
                    height: 400,
                    nullArtworkWidget: _buildVoxBigCover(song, pal),
                  )
                else
                  _buildVoxBigCover(song, pal),
              ],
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
    final currentPos = widget.controller.currentPosition;
    final lyrics = song.lyrics;

    if (lyrics.isNotEmpty) {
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
            final targetOffset = activeIndex * 52.0;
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
        child: VoxCard(
          color: pal.cardBg,
          borderColor: pal.dark,
          borderRadius: 28,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  VoxBadge(
                    text: 'KARAOKE SYNC MODE',
                    color: pal.cyan,
                    borderColor: pal.dark,
                  ),
                  const Spacer(),
                  if (widget.controller.isFetchingLyrics)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else ...[
                    GestureDetector(
                      onTap: () => widget.controller.importLrcFile(song),
                      child: Icon(Icons.folder_open, color: pal.text, size: 24),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: lyrics.isEmpty
                    ? Center(
                        child: Column(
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
                              style: GoogleFonts.epilogue(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: pal.dark.withOpacity(0.5),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap the folder icon above to\nimport an .lrc file manually.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.epilogue(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: pal.dark.withOpacity(0.5),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 140),
                        controller: _lyricsScrollController,
                        itemCount: lyrics.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final line = lyrics[idx];
                          final isPassed = currentPos >= line.time;
                          final isNextPassed = idx < lyrics.length - 1
                              ? currentPos >= lyrics[idx + 1].time
                              : false;
                          final isActive = isPassed && !isNextPassed;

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
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? pal.yellow
                                    : (isPassed ? pal.bg : Colors.transparent),
                                borderRadius: BorderRadius.circular(10),
                                border: isActive
                                    ? Border.all(color: pal.text, width: 2.5)
                                    : null,
                              ),
                              child: Text(
                                line.text,
                                style: GoogleFonts.epilogue(
                                  fontSize: isActive ? 16 : 14,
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


  void _showQueueBottomSheet(BuildContext context, dynamic pal) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return AnimatedBuilder(
          animation: widget.controller,
          builder: (ctx, _) {
            final queue = widget.controller.queue;
            final currentSong = widget.controller.currentSong;
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              decoration: BoxDecoration(
                color: pal.bg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                border: Border.all(color: pal.text, width: 4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'PLAY QUEUE',
                        style: GoogleFonts.epilogue(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: pal.text,
                        ),
                      ),
                      VoxBadge(
                        text: '${queue.length} TRACKS',
                        color: pal.yellow,
                        borderColor: pal.dark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: queue.isEmpty
                        ? Center(
                            child: Text(
                              'Queue is empty',
                              style: GoogleFonts.epilogue(
                                fontWeight: FontWeight.w700,
                                color: pal.text,
                              ),
                            ),
                          )
                        : ReorderableListView.builder(
                            physics: const BouncingScrollPhysics(),
                            itemCount: queue.length,
                            onReorder: (oldIndex, newIndex) {
                              widget.controller.reorderQueue(
                                oldIndex,
                                newIndex,
                              );
                            },
                            itemBuilder: (c, idx) {
                              final song = queue[idx];
                              final isPlaying = song.id == currentSong.id;
                              return Padding(
                                key: ValueKey('${song.id}_$idx'),
                                padding: const EdgeInsets.only(bottom: 10),
                                child: VoxCard(
                                  color: isPlaying ? pal.yellow : pal.cardBg,
                                  borderColor: pal.dark,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  onTap: () {
                                    widget.controller.playSong(song);
                                    Navigator.pop(ctx);
                                  },
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isPlaying
                                              ? pal.pink
                                              : pal.cyan,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: pal.dark,
                                            width: 2,
                                          ),
                                        ),
                                        child: isPlaying
                                            ? const Icon(
                                                Icons.graphic_eq,
                                                size: 16,
                                                color: Colors.white,
                                              )
                                            : Text(
                                                '${idx + 1}',
                                                style: GoogleFonts.epilogue(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 12,
                                                  color: pal.dark,
                                                ),
                                              ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              song.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.epilogue(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 14,
                                                color: isPlaying
                                                    ? pal.dark
                                                    : pal.text,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              song.artist,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12,
                                                color: isPlaying
                                                    ? pal.dark.withValues(
                                                        alpha: 0.7,
                                                      )
                                                    : pal.text.withValues(
                                                        alpha: 0.7,
                                                      ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _formatDuration(song.duration),
                                        style: GoogleFonts.epilogue(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                          color: isPlaying
                                              ? pal.dark
                                              : pal.text,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ReorderableDragStartListener(
                                        index: idx,
                                        child: Padding(
                                          padding: const EdgeInsets.all(4.0),
                                          child: Icon(
                                            Icons.drag_handle,
                                            color: isPlaying
                                                ? pal.dark
                                                : pal.text,
                                            size: 24,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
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
                border: Border.all(color: pal.text, width: 4),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'VOLUME CONTROL',
                        style: GoogleFonts.epilogue(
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
            );
          },
        );
      },
    );
  }

  void _showSongInfoSheet(BuildContext context, Song song, dynamic pal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).padding.bottom + 24,
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: BoxDecoration(
            color: pal.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: pal.text, width: 4),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TRACK INFORMATION',
                  style: GoogleFonts.epilogue(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: pal.text,
                  ),
                ),
                const SizedBox(height: 16),
                _buildInfoRow('TITLE', song.title, pal),
                _buildInfoRow('ARTIST', song.artist, pal),
                _buildInfoRow('ALBUM', song.album, pal),
                _buildInfoRow(
                  'ALBUM ARTIST',
                  song.albumArtist?.isNotEmpty == true
                      ? song.albumArtist!
                      : 'Unknown',
                  pal,
                ),
                _buildInfoRow(
                  'DURATION',
                  '${song.duration.inMinutes}:${(song.duration.inSeconds % 60).toString().padLeft(2, '0')}',
                  pal,
                ),
                _buildInfoRow('YEAR', song.year?.toString() ?? 'Unknown', pal),
                _buildInfoRow(
                  'TRACK',
                  song.trackNumber?.toString() ?? 'Unknown',
                  pal,
                ),
                _buildInfoRow('GENRE', song.genre, pal),
                _buildInfoRow('BPM', '${song.bpm}', pal),
                _buildInfoRow('PLAYS', '${song.playCount}', pal),
                if (song.dateAdded != null)
                  _buildInfoRow(
                    'ADDED',
                    DateTime.fromMillisecondsSinceEpoch(
                      song.dateAdded! * 1000,
                    ).toString().split(' ')[0],
                    pal,
                  ),
                _buildInfoRow(
                  'SOURCE',
                  song.isLocal ? 'Local Storage' : 'Stream',
                  pal,
                ),
                if (song.localFilePath != null)
                  _buildInfoRow('PATH', song.localFilePath!, pal),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value, dynamic pal) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: GoogleFonts.epilogue(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: pal.text.withOpacity(0.6),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.epilogue(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                color: pal.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
