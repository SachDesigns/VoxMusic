import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:audio_service/audio_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'models/song_model.dart';
import 'services/music_controller.dart';
import 'services/audio_handler.dart';
import 'theme/Vox_theme.dart';
import 'widgets/Vox_widgets.dart';
import 'widgets/song_options_menu.dart';
import 'screens/songs_screen.dart';
import 'screens/now_playing_screen.dart';
import 'screens/library_screen.dart';
import 'screens/artists_screen.dart';
import 'screens/albums_screen.dart';
import 'screens/genres_screen.dart';
import 'screens/folders_screen.dart';

import 'screens/settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VoxMusicApp());
}

class VoxMusicApp extends StatefulWidget {
  const VoxMusicApp({super.key});

  @override
  State<VoxMusicApp> createState() => _VoxMusicAppState();
}

class _VoxMusicAppState extends State<VoxMusicApp> {
  final MusicController _controller = MusicController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initEverything();
    });
  }

  Future<void> _initEverything() async {
    try {
      if (!kIsWeb && Platform.isAndroid) {
        final status = await Permission.notification.request();
        debugPrint('Notification permission: $status');
      }
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }

    try {
      debugPrint('AudioService: starting init...');
      final handler = await AudioService.init(
        builder: () => MyAudioHandler(),
        config: AudioServiceConfig(
          androidNotificationChannelId: 'com.Vox.player.channel.audio',
          androidNotificationChannelName: 'Music Playback',
          androidStopForegroundOnPause: false,
          androidNotificationOngoing: true,
          androidNotificationIcon: 'mipmap/ic_launcher',
        ),
      );
      _controller.setAudioHandler(handler);
      debugPrint('AudioService: init SUCCESS + handler connected');
    } catch (e) {
      debugPrint('AudioService: init FAILED - $e');
    }

    await _controller.initPrefs();
    await _controller.scanPhoneMusic();
    _controller.loadSystemVolume();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final pal = _controller.currentPalette;

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Vox Music',
          theme: ThemeData(
            scaffoldBackgroundColor: pal.bg,
            textTheme: GoogleFonts.spaceGroteskTextTheme(),
          ),
          home: VoxMainShell(controller: _controller),
        );
      },
    );
  }
}

class VoxMainShell extends StatefulWidget {
  final MusicController controller;

  const VoxMainShell({super.key, required this.controller});

  @override
  State<VoxMainShell> createState() => _VoxMainShellState();
}

class _VoxMainShellState extends State<VoxMainShell>
    with SingleTickerProviderStateMixin {
  int _currentTab = 0;
  bool _isNowPlayingExpanded = false;
  late AnimationController _floatController;

  final GlobalKey<LibraryScreenState> _libraryKey = GlobalKey();
  final GlobalKey<AlbumsScreenState> _albumsKey = GlobalKey();
  final GlobalKey<ArtistsScreenState> _artistsKey = GlobalKey();
  final GlobalKey<FoldersScreenState> _foldersKey = GlobalKey();
  final GlobalKey<GenresScreenState> _genresKey = GlobalKey();

  bool _handleTabBack() {
    final activeTab = widget.controller.activeTabs[_currentTab.clamp(0, widget.controller.activeTabs.length - 1)];
    switch (activeTab) {
      case 'library':
        return _libraryKey.currentState?.handleBack() ?? false;
      case 'albums':
        return _albumsKey.currentState?.handleBack() ?? false;
      case 'artists':
        return _artistsKey.currentState?.handleBack() ?? false;
      case 'folders':
        return _foldersKey.currentState?.handleBack() ?? false;
      case 'genres':
        return _genresKey.currentState?.handleBack() ?? false;
    }
    return false;
  }

  Widget _buildMultiSelectBar(dynamic pal) {
    final count = widget.controller.selectedSongIds.length;
    return VoxCard(
      color: pal.pink,
      borderColor: pal.dark,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: widget.controller.clearSelection,
                child: Icon(Icons.close, color: pal.cardBg, size: 28),
              ),
              const SizedBox(width: 12),
              Text(
                '$count SELECTED',
                style: GoogleFonts.epilogue(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: pal.cardBg,
                ),
              ),
            ],
          ),
          Row(
            children: [
              VoxIconButton(
                icon: Icons.playlist_add,
                color: pal.cardBg,
                iconColor: pal.dark,
                borderColor: pal.dark,
                size: 38,
                onTap: () {
                  final ids = widget.controller.selectedSongIds.toList();
                  final songs = widget.controller.allSongs.where((s) => ids.contains(s.id)).toList();
                  if (songs.isNotEmpty) {
                    showBulkAddToPlaylistSheet(
                      context, 
                      songs: songs, 
                      controller: widget.controller, 
                      pal: pal
                    );
                  }
                  widget.controller.clearSelection();
                },
              ),
              const SizedBox(width: 8),
              VoxIconButton(
                icon: Icons.delete,
                color: pal.cardBg,
                iconColor: pal.red,
                borderColor: pal.dark,
                size: 38,
                onTap: () async {
                  final ids = widget.controller.selectedSongIds.toList();
                  final songs = widget.controller.allSongs.where((s) => ids.contains(s.id)).toList();
                  if (songs.isNotEmpty) {
                    bool allSuccess = true;
                    for (final s in songs) {
                      final success = await widget.controller.deleteSong(s);
                      if (!success) allSuccess = false;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(allSuccess ? 'Deleted selected songs' : 'Failed to delete some songs')));
                  }
                  widget.controller.clearSelection();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  void _openNowPlaying() {
    setState(() => _isNowPlayingExpanded = true);
  }

  void _closeNowPlaying() {
    setState(() => _isNowPlayingExpanded = false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final pal = widget.controller.currentPalette;
        final song = widget.controller.currentSong;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            if (_isNowPlayingExpanded) {
              _closeNowPlaying();
              return;
            }
            if (_handleTabBack()) {
              return;
            }
            final targetIndex = widget.controller.activeTabs.indexOf('songs');
            final fallbackIndex = targetIndex != -1 ? targetIndex : 0;
            if (_currentTab != fallbackIndex) {
              setState(() => _currentTab = fallbackIndex);
              return;
            }
            await SystemNavigator.pop();
          },
          child: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: DottedBackgroundPainter(
                      dotColor: pal.dark.withValues(alpha: 0.08),
                    ),
                  ),
                ),

              AnimatedBuilder(
                animation: _floatController,
                builder: (context, child) {
                  final double floatY = math.sin(_floatController.value * math.pi * 2) * 12;
                  final double angle = _floatController.value * math.pi * 2;
                  return Opacity(
                    opacity: 0.3,
                    child: Stack(
                      children: [
                      Positioned(
                        top: 70 + floatY,
                        right: 25,
                        child: Transform.rotate(
                          angle: angle * 0.5,
                          child: CustomPaint(
                            size: const Size(36, 36),
                            painter: TrianglePainter(color: pal.yellow, darkColor: pal.dark),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 180 + floatY,
                        left: 20,
                        child: CustomPaint(
                          size: const Size(60, 40),
                          painter: SquigglePainter(color: pal.pink),
                        ),
                      ),
                    ],
                  ));
                },
              ),

              SafeArea(
                child: IndexedStack(
                  index: _currentTab.clamp(0, widget.controller.activeTabs.length - 1),
                  children: widget.controller.activeTabs.map((id) => _buildScreenForTab(id)).toList(),
                ),
              ),

              AnimatedPositioned(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOutCubic,
                left: 16,
                right: 16,
                bottom: _isNowPlayingExpanded ? -100 : 14,
                child: _buildVoxBottomNav(pal),
              ),

              AnimatedPositioned(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeInOutCubicEmphasized,
                left: _isNowPlayingExpanded ? 0 : 16,
                right: _isNowPlayingExpanded ? 0 : 16,
                top: _isNowPlayingExpanded
                    ? 0
                    : (widget.controller.hasActivePlayback
                        ? MediaQuery.of(context).size.height - 168
                        : MediaQuery.of(context).size.height + 150),
                bottom: _isNowPlayingExpanded
                    ? 0
                    : (widget.controller.hasActivePlayback ? 84 : -250),
                child: IgnorePointer(
                  ignoring: !_isNowPlayingExpanded && !widget.controller.hasActivePlayback,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeInOutCubicEmphasized,
                    decoration: BoxDecoration(
                      color: _isNowPlayingExpanded ? Colors.transparent : pal.yellow,
                      borderRadius: BorderRadius.circular(_isNowPlayingExpanded ? 0 : 16),
                      border: Border.all(
                        color: _isNowPlayingExpanded ? Colors.transparent : pal.dark,
                        width: _isNowPlayingExpanded ? 0 : 3,
                      ),
                      boxShadow: _isNowPlayingExpanded
                          ? []
                          : [
                              BoxShadow(
                                color: pal.dark,
                                offset: const Offset(4, 4),
                              ),
                            ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(_isNowPlayingExpanded ? 0 : 13),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        layoutBuilder: (currentChild, previousChildren) => Stack(
                          fit: StackFit.expand,
                          children: [
                            ...previousChildren,
                            if (currentChild != null) currentChild,
                          ],
                        ),
                        child: _isNowPlayingExpanded
                            ? KeyedSubtree(
                                key: const ValueKey('expanded_now_playing_screen'),
                                child: NowPlayingScreen(
                                  controller: widget.controller,
                                  onBack: _closeNowPlaying,
                                ),
                              )
                            : KeyedSubtree(
                                key: const ValueKey('collapsed_mini_player_card'),
                                child: _buildFloatingMiniPlayer(song, pal),
                              ),
                      ),
                    ),
                  ),
                ),
              ),

              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOutCubic,
                left: 16,
                right: 16,
                bottom: widget.controller.isSelectionMode ? 14 : -100,
                child: _buildMultiSelectBar(pal),
              ),
            ],
          ),
        ),
      );
      },
    );
  }

  Widget _buildFloatingMiniPlayer(Song song, dynamic pal) {
    return GestureDetector(
      onTap: _openNowPlaying,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                VoxSongCover(
                  song: song,
                  size: 44,
                  borderRadius: 10,
                  isPlaying: widget.controller.isPlaying,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.epilogue(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: pal.dark,
                        ),
                      ),
                      Text(
                        song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: pal.dark.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ),
                VoxIconButton(
                  icon: widget.controller.isPlaying ? Icons.pause : Icons.play_arrow,
                  color: widget.controller.isPlaying ? pal.pink : pal.cardBg,
                  iconColor: widget.controller.isPlaying ? pal.dark : pal.text,
                  borderColor: pal.dark,
                  size: 40,
                  iconSize: 22,
                  onTap: widget.controller.togglePlay,
                ),
                const SizedBox(width: 8),
                VoxIconButton(
                  icon: Icons.skip_next,
                  color: pal.cardBg,
                  iconColor: pal.text,
                  borderColor: pal.dark,
                  size: 40,
                  iconSize: 22,
                  onTap: widget.controller.nextSong,
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: widget.controller.progress,
                backgroundColor: pal.dark.withOpacity(0.15),
                valueColor: AlwaysStoppedAnimation<Color>(pal.pink),
                minHeight: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScreenForTab(String tabId) {
    switch (tabId) {
      case 'songs':
        return SongsScreen(
          controller: widget.controller,
          onOpenNowPlaying: _openNowPlaying,
        );
      case 'library':
        return LibraryScreen(
          key: _libraryKey,
          controller: widget.controller,
          onOpenNowPlaying: _openNowPlaying,
        );
      case 'albums':
        return AlbumsScreen(
          key: _albumsKey,
          controller: widget.controller,
          onOpenNowPlaying: _openNowPlaying,
        );
      case 'artists':
        return ArtistsScreen(
          key: _artistsKey,
          controller: widget.controller,
          onOpenNowPlaying: _openNowPlaying,
        );
      case 'folders':
        return FoldersScreen(
          key: _foldersKey,
          controller: widget.controller,
          onOpenNowPlaying: _openNowPlaying,
        );
      case 'genres':
        return GenresScreen(
          key: _genresKey,
          controller: widget.controller,
          onOpenNowPlaying: _openNowPlaying,
        );

      case 'settings':
      case 'themes':
      default:
        return SettingsScreen(controller: widget.controller);
    }
  }

  Map<String, dynamic> _getTabInfo(String tabId) {
    switch (tabId) {
      case 'songs':
        return {'icon': Icons.music_note, 'label': 'Songs'};
      case 'library':
        return {'icon': Icons.library_music, 'label': 'Library'};
      case 'albums':
        return {'icon': Icons.album, 'label': 'Albums'};
      case 'artists':
        return {'icon': Icons.people, 'label': 'Artists'};
      case 'folders':
        return {'icon': Icons.folder, 'label': 'Folders'};
      case 'genres':
        return {'icon': Icons.category, 'label': 'Genres'};

      case 'settings':
      case 'themes':
      default:
        return {'icon': Icons.settings, 'label': 'Settings'};
    }
  }

  Widget _buildVoxBottomNav(dynamic pal) {
    final navItems = widget.controller.activeTabs.map((id) => _getTabInfo(id)).toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: pal.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pal.dark, width: 3),
        boxShadow: [
          BoxShadow(
            color: pal.dark,
            offset: const Offset(4, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(navItems.length, (idx) {
          final isSelected = _currentTab == idx;
          final item = navItems[idx];

          return GestureDetector(
            onTap: () => setState(() => _currentTab = idx),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? pal.pink : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: isSelected
                    ? Border.all(color: pal.dark, width: 2.5)
                    : null,
              ),
              child: Row(
                children: [
                  Icon(
                    item['icon'] as IconData,
                    color: isSelected ? Colors.white : pal.text,
                    size: 22,
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 6),
                    Text(
                      (item['label'] as String).toUpperCase(),
                      style: GoogleFonts.epilogue(
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}