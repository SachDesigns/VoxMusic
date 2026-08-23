import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb, PlatformDispatcher;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:audio_service/audio_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models/song_model.dart';
import 'services/music_controller.dart';
import 'services/audio_handler.dart';
import 'services/update_service.dart';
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

final GlobalKey<NavigatorState> globalNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;


  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    if (details.silent) return;

    final errorStr = details.exceptionAsString();

    if (errorStr.contains('overflow') || errorStr.contains('RenderFlex')) return;

    _showCrashDialog(errorStr, details.stack?.toString() ?? 'No stack trace');
  };


  PlatformDispatcher.instance.onError = (error, stack) {
    _showCrashDialog(error.toString(), stack.toString());
    return true;
  };


  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: const Color(0xFF1E1E2C), // Dark premium color
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.warning_rounded, color: Color(0xFFFF3333), size: 70),
              const SizedBox(height: 20),
              Text(
                'Oops! UI Crashed',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      '${details.exceptionAsString()}\n\n${details.stack}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'monospace'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF3333),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  _sendEmailReport(details.exceptionAsString(), details.stack?.toString() ?? '');
                },
                icon: const Icon(Icons.send_rounded),
                label: Text('REPORT ISSUE', style: GoogleFonts.outfit(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  };

  runApp(const VoxMusicApp());
}

bool _isDialogShowing = false;
String? _lastCrashError;
DateTime? _lastCrashTime;

void _showCrashDialog(String error, String stackTrace) {
  if (_isDialogShowing) return;
  

  final now = DateTime.now();
  if (_lastCrashTime != null && now.difference(_lastCrashTime!).inSeconds < 5) return;
  if (_lastCrashError == error) return;
  
  _lastCrashError = error;
  _lastCrashTime = now;
  
  final context = globalNavigatorKey.currentContext;
  if (context != null) {
    _isDialogShowing = true;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E2C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFFF3333), width: 2),
          ),
          title: Row(
            children: [
              const Icon(Icons.bug_report, color: Color(0xFFFF3333)),
              const SizedBox(width: 10),
              Text('App Crashed!', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Text(
              'An unexpected error occurred.\n\nError: $error',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _isDialogShowing = false;
                Navigator.of(context).pop();
              },
              child: const Text('DISMISS', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF3333),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                _sendEmailReport(error, stackTrace);
              },
              icon: const Icon(Icons.share, size: 18),
              label: Text('REPORT ISSUE', style: GoogleFonts.outfit(fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    ).then((_) => _isDialogShowing = false);
  }
}

Future<void> _sendEmailReport(String error, String stackTrace) async {
  final body = 'Vox Music Crash Report:\n\nError: $error\n\nStack Trace:\n$stackTrace';
  
  String? encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((MapEntry<String, String> e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  final Uri emailLaunchUri = Uri(
    scheme: 'mailto',
    path: 'leafdesignsqueries@gmail.com',
    query: encodeQueryParameters(<String, String>{
      'subject': 'Vox Music Crash Report',
      'body': body,
    }),
  );

  try {
    if (await canLaunchUrl(emailLaunchUri)) {
      await launchUrl(emailLaunchUri);
    } else {
      SharePlus.instance.share(
        ShareParams(
          text: 'Please send to leafdesignsqueries@gmail.com\n\n$body',
          subject: 'Vox Music Crash Report',
        ),
      );
    }
  } catch (_) {
    SharePlus.instance.share(
      ShareParams(
        text: 'Please send to leafdesignsqueries@gmail.com\n\n$body',
        subject: 'Vox Music Crash Report',
      ),
    );
  }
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
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.vox.player.channel.audio',
          androidNotificationChannelName: 'Music Playback',
          androidStopForegroundOnPause: false,
          androidNotificationOngoing: false,
          androidNotificationIcon: 'drawable/music_icon',
        ),
      );
      _controller.setAudioHandler(handler);
      debugPrint('AudioService: init SUCCESS + handler connected');
    } catch (e) {
      debugPrint('AudioService: init FAILED - $e');
    }

    await _controller.initPrefs();
    _controller.loadSystemVolume();
    await _controller.scanPhoneMusic();
    
    void handleWidgetUri(Uri? uri) {
      if (uri != null && uri.scheme == 'vox' && uri.host == 'play') {
        final id = uri.queryParameters['id'];
        if (id != null) {
          try {
            final songToPlay = _controller.allSongs.firstWhere((s) => s.id == id);
            _controller.playSong(songToPlay);
          } catch (_) {}
        }
      }
    }

    HomeWidget.setAppGroupId('VoxWidgets');
    HomeWidget.widgetClicked.listen(handleWidgetUri);
    HomeWidget.initiallyLaunchedFromHomeWidget().then(handleWidgetUri);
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
          navigatorKey: globalNavigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'Vox Music',
          theme: ThemeData(
            scaffoldBackgroundColor: pal.bg,
            textTheme: GoogleFonts.outfitTextTheme().copyWith(
              bodyLarge: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              bodyMedium: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              bodySmall: GoogleFonts.outfit(fontWeight: FontWeight.w500),
              titleLarge: GoogleFonts.outfit(fontWeight: FontWeight.w700),
              titleMedium: GoogleFonts.outfit(fontWeight: FontWeight.w700),
              titleSmall: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              labelLarge: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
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
                style: GoogleFonts.outfit(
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
                    final allSuccess = await widget.controller.deleteSongs(songs);
                    if (!mounted) return;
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateService.checkForUpdates(context);
    });
    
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

  void _openArtistFromNowPlaying(String artistName) {
    _closeNowPlaying();
    final artistTabIdx = widget.controller.activeTabs.indexOf('artists');
    if (artistTabIdx != -1) {
      setState(() {
        _currentTab = artistTabIdx;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _artistsKey.currentState?.selectArtist(artistName);
      });
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => Scaffold(
            body: SafeArea(
              child: ArtistsScreen(
                controller: widget.controller,
                onOpenNowPlaying: _openNowPlaying,
                initialArtist: artistName,
              ),
            ),
          ),
        ),
      );
    }
  }

  void _openAlbumFromNowPlaying(String albumName) {
    _closeNowPlaying();
    final albumTabIdx = widget.controller.activeTabs.indexOf('albums');
    if (albumTabIdx != -1) {
      setState(() {
        _currentTab = albumTabIdx;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _albumsKey.currentState?.selectAlbum(albumName);
      });
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => Scaffold(
            body: SafeArea(
              child: AlbumsScreen(
                controller: widget.controller,
                onOpenNowPlaying: _openNowPlaying,
                initialAlbum: albumName,
              ),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final pal = widget.controller.currentPalette;
        final song = widget.controller.currentSong;
        final bottomInset = MediaQuery.of(context).padding.bottom;
        final Brightness iconBrightness = Theme.of(context).brightness == Brightness.light ? Brightness.dark : Brightness.light;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness: iconBrightness,
            systemNavigationBarContrastEnforced: false,
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: iconBrightness,
            systemStatusBarContrastEnforced: false,
          ),
          child: PopScope(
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
            extendBody: true,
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
                bottom: _isNowPlayingExpanded ? -100 : (14 + bottomInset),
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
                        ? MediaQuery.of(context).size.height - 168 - bottomInset
                        : MediaQuery.of(context).size.height + 150),
                bottom: _isNowPlayingExpanded
                    ? 0
                    : (widget.controller.hasActivePlayback ? (84 + bottomInset) : -250),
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
                            ?currentChild,
                          ],
                        ),
                        child: _isNowPlayingExpanded
                            ? KeyedSubtree(
                                key: const ValueKey('expanded_now_playing_screen'),
                                child: NowPlayingScreen(
                                  controller: widget.controller,
                                  onBack: _closeNowPlaying,
                                  onSelectArtist: _openArtistFromNowPlaying,
                                  onSelectAlbum: _openAlbumFromNowPlaying,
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
                bottom: widget.controller.isSelectionMode ? (14 + bottomInset) : -100,
                child: _buildMultiSelectBar(pal),
              ),
            ],
          ),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                        style: GoogleFonts.outfit(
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
            ValueListenableBuilder<PositionData>(
              valueListenable: widget.controller.positionNotifier,
              builder: (context, positionData, child) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: positionData.progress,
                    backgroundColor: pal.dark.withOpacity(0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(pal.pink),
                    minHeight: 4,
                  ),
                );
              },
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
            onTap: () {
              if (widget.controller.hapticsEnabled) {
                widget.controller.triggerHaptic();
              }
              setState(() => _currentTab = idx);
            },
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
                      style: GoogleFonts.outfit(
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
