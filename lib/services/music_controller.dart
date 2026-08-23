import 'dart:async';
import 'dart:io' show Platform, File;
import 'dart:math' as math;
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:file_picker/file_picker.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:audiotags/audiotags.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:home_widget/home_widget.dart';
import '../models/song_model.dart';
import '../theme/Vox_theme.dart';
import 'audio_handler.dart';
import 'package:flutter/services.dart';
import '../widgets/Vox_widgets.dart';

enum RepeatMode { off, all, one }
enum SongSortType { 
  titleAZ, titleZA, 
  dateAddedNewest, dateAddedOldest, 
  durationLongest, durationShortest, 
  artistAZ, artistZA 
}

class PositionData {
  final Duration position;
  final double progress;
  PositionData(this.position, this.progress);
}

class MusicController extends ChangeNotifier with WidgetsBindingObserver {
  static const _ringtoneChannel = MethodChannel('com.vox.music/ringtone');
  static const _eqChannel = MethodChannel('com.vox.music/eq');
  static const _audioChannel = MethodChannel('com.Vox.player/audio_devices');
  static const _intentChannel = MethodChannel('com.vox.music/intent');
  int _maxSystemVolume = 15;
  
  Future<bool> setRingtone(Song song) async {
    if (song.localFilePath == null || song.localFilePath!.isEmpty) return false;
    try {
      final bool? result = await _ringtoneChannel.invokeMethod('setRingtone', {'path': song.localFilePath});
      return result ?? false;
    } catch (e) {
      debugPrint('Error setting ringtone: $e');
      return false;
    }
  }
  final ja.AudioPlayer _audioPlayer = ja.AudioPlayer();
  SharedPreferences? _prefs;

  MyAudioHandler? _audioHandler;
  
  void setAudioHandler(MyAudioHandler handler) {
    _audioHandler = handler;
    handler.attachAudioPlayer(_audioPlayer);
    handler.onPlayRequest = () {
      if (!isPlaying) togglePlay();
    };
    handler.onPauseRequest = () {
      if (isPlaying) togglePlay();
    };
    handler.onNextRequest = nextSong;
    handler.onPrevRequest = prevSong;
    handler.onStopRequest = stopSong;
    handler.onSeekRequest = (position) {
      seekTo(position.inMilliseconds / currentSong.duration.inMilliseconds);
    };
    handler.onPlayFromMediaIdRequest = (mediaId) {
      try {
        final songToPlay = _allSongs.firstWhere(
          (s) => s.deviceId.toString() == mediaId || s.id == mediaId,
        );
        playSong(songToPlay);
      } catch (e) {
        debugPrint("Could not find song with id $mediaId");
      }
    };
    handler.onFavoriteToggleRequest = (mediaId) {
      try {
        final songToToggle = _allSongs.firstWhere(
          (s) => s.deviceId.toString() == mediaId || s.id == mediaId,
        );
        toggleFavorite(songToToggle);
        _updateWidget();
      } catch (e) {
        debugPrint("Could not find song to favorite with id $mediaId");
      }
    };
    _updateNotificationMediaItem(currentSong);
  }

  int _currentPaletteIndex = 0;
  ThemePalette get currentPalette => VoxTheme.palettes[_currentPaletteIndex];

  bool _hapticsEnabled = true;
  static bool globalHapticsEnabled = true;
  bool get hapticsEnabled => _hapticsEnabled;

  void toggleHaptics() {
    _hapticsEnabled = !_hapticsEnabled;
    globalHapticsEnabled = _hapticsEnabled;
    _prefs?.setBool('haptics_enabled', _hapticsEnabled);
    notifyListeners();
  }

  void triggerHaptic() {
    if (_hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  void triggerHapticSelection() {
    if (_hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void setThemePalette(int index) {
    _currentPaletteIndex = index % VoxTheme.palettes.length;
    _prefs?.setInt('theme_palette', _currentPaletteIndex);
    notifyListeners();
  }



  late List<Song> _allSongs;
  late List<Playlist> _playlists;
  List<Song> _queue = [];
  int _currentIndex = 0;
  final List<Song> _history = [];

  bool _hasActivePlayback = false;
  bool get hasActivePlayback => _hasActivePlayback;

  String? _playingCollectionTitle;
  String? get playingCollectionTitle => _playingCollectionTitle;

  bool _isSelectionMode = false;
  bool get isSelectionMode => _isSelectionMode;

  final Set<String> _selectedSongIds = {};
  Set<String> get selectedSongIds => _selectedSongIds;

  bool _hasIncrementedPlayCount = false;

  Map<String, List<Song>>? _folderMapCache;
  Map<String, List<Song>>? _albumMapCache;

  void _invalidateMapsCache() {
    _folderMapCache = null;
    _albumMapCache = null;
  }

  Map<String, List<Song>> getFolderMap() {
    if (_folderMapCache != null) return _folderMapCache!;
    final Map<String, List<Song>> folderMap = {};
    for (final s in _allSongs) {
      String folder = 'Music Library';
      if (s.localFilePath != null && s.localFilePath!.isNotEmpty) {
        final path = s.localFilePath!.replaceAll('\\', '/');
        final parts = path.split('/').where((p) => p.isNotEmpty).toList();
        if (parts.length >= 2) {
          folder = parts[parts.length - 2];
        } else {
          folder = 'Internal Music';
        }
      }
      folderMap.putIfAbsent(folder, () => []).add(s);
    }
    _folderMapCache = folderMap;
    return folderMap;
  }

  Map<String, List<Song>> getAlbumMap() {
    if (_albumMapCache != null) return _albumMapCache!;
    final Map<String, List<Song>> albumMap = {};
    for (final s in _allSongs) {
      final a = s.album.trim().isEmpty ? 'Single Track' : s.album.trim();
      albumMap.putIfAbsent(a, () => []).add(s);
    }
    _albumMapCache = albumMap;
    return albumMap;
  }

  List<String> _activeTabs = ['songs', 'library', 'albums', 'folders', 'settings'];
  List<String> get activeTabs => _activeTabs;

  void updateActiveTabs(List<String> newTabs) {
    if (newTabs.isNotEmpty && newTabs.length <= 5) {
      final list = List<String>.from(newTabs);
      if (!list.contains('settings') && !list.contains('themes')) {
        if (list.length >= 5) {
          list[list.length - 1] = 'settings';
        } else {
          list.add('settings');
        }
      }
      _activeTabs = list;
      _prefs?.setStringList('active_tabs', _activeTabs);
      notifyListeners();
    }
  }

  SongSortType _sortType = SongSortType.titleAZ;
  SongSortType get sortType => _sortType;

  void setSortType(SongSortType type) {
    _sortType = type;
    _prefs?.setInt('song_sort_type', type.index);
    HomeWidget.saveWidgetData<int>('sortType', type.index);
    _sortSongs();
    
    if (playingCollectionTitle == 'ALL TRACKS' || playingCollectionTitle == null) {
      if (_queue.isNotEmpty && _currentIndex < _queue.length) {
        final currentId = _queue[_currentIndex].id;
        _queue = List.from(_allSongs);
        _currentIndex = _queue.indexWhere((s) => s.id == currentId);
        if (_currentIndex == -1) _currentIndex = 0;
      } else {
        _queue = List.from(_allSongs);
      }
    }
    _updateWidget();
    notifyListeners();
  }

  void _sortSongs() {
    switch (_sortType) {
      case SongSortType.titleAZ:
        _allSongs.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case SongSortType.titleZA:
        _allSongs.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
        break;
      case SongSortType.dateAddedNewest:
        _allSongs.sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
        break;
      case SongSortType.dateAddedOldest:
        _allSongs.sort((a, b) => (a.dateAdded ?? 0).compareTo(b.dateAdded ?? 0));
        break;
      case SongSortType.durationLongest:
        _allSongs.sort((a, b) => b.duration.compareTo(a.duration));
        break;
      case SongSortType.durationShortest:
        _allSongs.sort((a, b) => a.duration.compareTo(b.duration));
        break;
      case SongSortType.artistAZ:
        _allSongs.sort((a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
        break;
      case SongSortType.artistZA:
        _allSongs.sort((a, b) => b.artist.toLowerCase().compareTo(a.artist.toLowerCase()));
        break;
    }
  }

  List<Song> get allSongs => _allSongs;
  List<Playlist> get playlists => _playlists;
  List<Song> get queue => _queue;
  List<Song> get history => _history;
  int get currentIndex => _currentIndex;

  Song get currentSong {
    if (_queue.isNotEmpty && _currentIndex < _queue.length) {
      return _queue[_currentIndex];
    }
    if (_allSongs.isNotEmpty) {
      return _allSongs.first;
    }
    return Song(
      id: 'empty_phone',
      title: 'NO PHONE MUSIC DETECTED YET',
      artist: 'Tap Scan or Open Device Music',
      album: 'Phone Storage',
      duration: const Duration(minutes: 0, seconds: 0),
      coverColor: const Color(0xFFFFDE00),
      accentColor: const Color(0xFFFF0080),
      bpm: 120,
      genre: 'Phone Audio',
      lyrics: const [],
    );
  }

  bool _isPlaying = false;
  bool get isPlaying => (currentSong.isLocal && _isSourceSet) ? _audioPlayer.playing : _isPlaying;

  bool _isSourceSet = false;

  double _progress = 0.0;
  double get progress => _progress;

  Duration _currentPosition = Duration.zero;
  Duration get currentPosition => _currentPosition;

  final ValueNotifier<PositionData> positionNotifier = ValueNotifier(PositionData(Duration.zero, 0.0));

  double _volume = 0.85;
  double get volume => _volume;

  bool _wasPausedByVolume = false;

  Future<void> loadSystemVolume() async {
    try {
      final result = await _audioChannel.invokeMethod('getSystemVolume');
      if (result != null) {
        final current = (result['current'] as int?) ?? 0;
        final max = (result['max'] as int?) ?? 15;
        _maxSystemVolume = max;
        final newVolume = (current / max).clamp(0.0, 1.0);
        
        if (newVolume == 0.0 && _volume > 0.0 && _isPlaying) {
          _wasPausedByVolume = true;
          togglePlay();
        } else if (newVolume > 0.0 && _volume == 0.0 && !_isPlaying && _wasPausedByVolume) {
          _wasPausedByVolume = false;
          togglePlay();
        }
        
        if (_volume != newVolume) {
          _volume = newVolume;
          notifyListeners();
        }
      }
    } catch (_) {}
  }


  bool _isShuffle = false;
  bool get isShuffle => _isShuffle;

  RepeatMode _repeatMode = RepeatMode.off;
  RepeatMode get repeatMode => _repeatMode;



  List<double> eqBands = [2.5, 1.0, 0.0, -1.0, 1.5, 3.0, 4.0];
  double reverbLevel = 0.0;
  double surroundLevel = 0.0;
  
  bool isEqEnabled = true;


  String activeEqPresetName = 'Vox Bass Boost';

  Timer? _sleepTimer;
  int _sleepMinutesRemaining = 0;
  int get sleepMinutesRemaining => _sleepMinutesRemaining;
  bool get isSleepTimerActive => _sleepTimer != null && _sleepMinutesRemaining > 0;

  int minAudioDurationSeconds = 30;
  List<String> _excludedFolders = [];
  List<String> get excludedFolders => _excludedFolders;

  bool _isImmersiveMode = false;
  bool get isImmersiveMode => _isImmersiveMode;

  Future<void> setImmersiveMode(bool value) async {
    _isImmersiveMode = value;
    await _prefs?.setBool('immersive_mode', value);
    _applyImmersiveMode();
    notifyListeners();
  }

  void _applyImmersiveMode() {
    if (_isImmersiveMode) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  Future<void> addExcludedFolder(String path) async {
    if (!_excludedFolders.contains(path)) {
      _excludedFolders.add(path);
      await _prefs?.setStringList('excluded_folders', _excludedFolders);
      notifyListeners();
      await scanPhoneMusic();
    }
  }

  Future<void> removeExcludedFolder(String path) async {
    if (_excludedFolders.contains(path)) {
      _excludedFolders.remove(path);
      await _prefs?.setStringList('excluded_folders', _excludedFolders);
      notifyListeners();
      await scanPhoneMusic();
    }
  }

  Timer? _playbackTimer;


  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _prefs?.setInt('last_played_position', _currentPosition.inMilliseconds);
    }
  }

  MusicController() {
    _allSongs = [];
    _playlists = [];
    _queue = [];
    _currentIndex = 0;
    // just_audio handles audio focus automatically

    int lastNotifyTime = 0;
    _audioPlayer.positionStream.listen((pos) {
      if (currentSong.isLocal) {
        _currentPosition = pos;
        int total = currentSong.duration.inMilliseconds;
        if (total > 0) {
          _progress = (pos.inMilliseconds / total).clamp(0.0, 1.0);
          
          if (_progress >= 0.6 && !_hasIncrementedPlayCount) {
            currentSong.playCount++;
            _hasIncrementedPlayCount = true;
            final key = _getSongStorageKey(currentSong);
            _playCounts[key] = currentSong.playCount;
            _savePlayCounts();
            notifyListeners();
          }
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - lastNotifyTime > 200) {
          lastNotifyTime = now;
          positionNotifier.value = PositionData(_currentPosition, _progress);
        }
      }
    });

    _audioPlayer.playerStateStream.listen((state) {
      if (currentSong.isLocal) {
        final bool isPlayingNow = state.playing;
        if (_isPlaying != isPlayingNow) {
          _isPlaying = isPlayingNow;
          _audioHandler?.syncPlayingState(_isPlaying, position: _currentPosition);
          _updateWidget();
          notifyListeners();
        }
      }
    });

    _audioPlayer.processingStateStream.listen((state) {
      if (state == ja.ProcessingState.completed) {
        if (_repeatMode == RepeatMode.one) {
          _progress = 0.0;
          _currentPosition = Duration.zero;
          _playCurrentSongAudio();
          notifyListeners();
        } else {
          nextSong();
        }
      }
    });
  }

  Future<void> initPrefs() async {
    WidgetsBinding.instance.addObserver(this);
    _prefs ??= await SharedPreferences.getInstance();
    
    if (_prefs!.containsKey('song_sort_type')) {
      final idx = _prefs!.getInt('song_sort_type') ?? 0;
      if (idx >= 0 && idx < SongSortType.values.length) {
        _sortType = SongSortType.values[idx];
      }
    }
    await HomeWidget.saveWidgetData<int>('sortType', _sortType.index);
    

    if (_prefs!.containsKey('theme_palette')) {
      _currentPaletteIndex = _prefs!.getInt('theme_palette') ?? 0;
    }
    

    if (_prefs!.containsKey('shuffle_mode')) {
      _isShuffle = _prefs!.getBool('shuffle_mode') ?? false;
    }
    if (_prefs!.containsKey('repeat_mode')) {
      _repeatMode = RepeatMode.values[_prefs!.getInt('repeat_mode') ?? 0];
    }
    

    if (_prefs!.containsKey('active_tabs')) {
      final tabs = _prefs!.getStringList('active_tabs');
      if (tabs != null && tabs.isNotEmpty) {

        final validTabs = tabs.where((t) => t != 'queue').toList();
        if (validTabs.isNotEmpty) {
          _activeTabs = validTabs;
        }
      }
    }
    

    if (_prefs!.containsKey('min_audio_duration')) {
      minAudioDurationSeconds = _prefs!.getInt('min_audio_duration') ?? 30;
    }

    if (_prefs!.containsKey('excluded_folders')) {
      _excludedFolders = _prefs!.getStringList('excluded_folders') ?? [];
    }
    
    if (_prefs!.containsKey('immersive_mode')) {
      _isImmersiveMode = _prefs!.getBool('immersive_mode') ?? false;
    }
    _applyImmersiveMode();
    
    if (_prefs!.containsKey('haptics_enabled')) {
      _hapticsEnabled = _prefs!.getBool('haptics_enabled') ?? true;
      globalHapticsEnabled = _hapticsEnabled;
    }

    _loadPersistedSongData();
    _loadPlaylists();
    
    _setupIntentHandler();
    
    notifyListeners();
  }

  Future<void> setMinAudioDuration(int seconds) async {
    minAudioDurationSeconds = seconds;
    await _prefs?.setInt('min_audio_duration', seconds);
    notifyListeners();

    await scanPhoneMusic();
  }

  Future<void> scanPhoneMusic() async {
    try {
      if (kIsWeb) return;
      try {
        if (!Platform.isAndroid && !Platform.isIOS) return;
      } catch (_) {
        return;
      }

      _prefs ??= await SharedPreferences.getInstance();

      final OnAudioQuery audioQuery = OnAudioQuery();
      bool permissionOK = false;
      try {
        permissionOK = await audioQuery.permissionsStatus();
        if (!permissionOK) {
          permissionOK = await audioQuery.permissionsRequest();
        }
      } catch (e) {
        debugPrint('Permission request error: $e');

      }

      if (!permissionOK) {
        debugPrint('Phone audio permission not granted yet.');
        return;
      }

      final List<SongModel> songs = await audioQuery.querySongs(
        sortType: null,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      if (songs.isNotEmpty) {
        final colors = [
          const Color(0xFFFFDE00),
          const Color(0xFFFF0080),
          const Color(0xFF00FFFF),
          const Color(0xFF8A2BE2),
          const Color(0xFFFF3333),
        ];

        final existingNonMediaStoreSongs = _allSongs.where((s) => s.id.startsWith('external_') || s.id.startsWith('local_')).toList();
        
        _allSongs.clear();
        final phoneSongIds = <String>[];

        for (int i = 0; i < songs.length; i++) {
          if (i % 50 == 0) {
            await Future.delayed(Duration.zero);
          }
          final item = songs[i];
          

          final int durationMs = item.duration ?? 0;
          if (durationMs > 0 && durationMs < (minAudioDurationSeconds * 1000)) {
            continue;
          }

          final filePath = item.data.isNotEmpty ? item.data : (item.uri ?? '');
          if (filePath.isEmpty) continue;

          bool isExcluded = false;
          for (final folder in _excludedFolders) {
            if (filePath.startsWith(folder)) {
              isExcluded = true;
              break;
            }
          }
          if (isExcluded) continue;

          final storageKey = filePath.isNotEmpty ? filePath : 'device_${item.id}';
          final playCount = _playCounts[storageKey] ?? _playCounts['device_${item.id}'] ?? 0;
          final isFavorite = _favoriteSongKeys.contains(storageKey) || _favoriteSongKeys.contains('device_${item.id}');

          final id = 'phone_${item.id}_$i';
          final newSong = Song(
            id: id,
            deviceId: item.id,
            title: item.title,
            artist: item.artist ?? 'Phone Artist',
            album: item.album ?? 'Phone Album',
            duration: Duration(milliseconds: item.duration ?? 210000),
            coverColor: colors[i % colors.length],
            accentColor: colors[(i + 1) % colors.length],
            bpm: 120,
            genre: item.genre != null && item.genre!.isNotEmpty ? item.genre! : 'Unknown Genre',
            dateAdded: item.dateAdded,
            dateModified: item.dateModified,
            year: item.getMap['year'] is int ? item.getMap['year'] as int : int.tryParse(item.getMap['year']?.toString() ?? ''),
            trackNumber: item.track,
            localFilePath: filePath,
            isLocal: true,
            lyrics: _getLyricsForLocalFile(filePath, item.id.toString()),
            isFavorite: isFavorite,
            playCount: playCount,
            composer: item.composer,
            fileSize: item.size,
            fileExtension: item.fileExtension,
          );
          _allSongs.add(newSong);
          _invalidateMapsCache();
          phoneSongIds.add(id);
        }

        _allSongs.insertAll(0, existingNonMediaStoreSongs);
        _sortSongs();
        
        String? currentPlayingId;
        if (_hasActivePlayback && _queue.isNotEmpty && _currentIndex < _queue.length) {
          currentPlayingId = _queue[_currentIndex].id;
        }

        _queue = List.from(_allSongs);
        _currentIndex = 0;
        
        if (currentPlayingId != null) {
          final idx = _queue.indexWhere((s) => s.id == currentPlayingId);
          if (idx != -1) {
            _currentIndex = idx;
          } else {

            _hasActivePlayback = false;
            _isPlaying = false;
            _progress = 0.0;
            _currentPosition = Duration.zero;
            await _audioPlayer.stop();
          }
        } else if (_prefs != null && _prefs!.containsKey('last_played_song_id')) {
          final lastId = _prefs!.getString('last_played_song_id');
          final idx = _queue.indexWhere((s) => s.id == lastId);
          if (idx != -1) {
            _currentIndex = idx;
            _hasActivePlayback = true;
            
            final lastPos = _prefs!.getInt('last_played_position') ?? 0;
            if (lastPos > 0) {
              _currentPosition = Duration(milliseconds: lastPos);
              if (currentSong.duration.inMilliseconds > 0) {
                _progress = (lastPos / currentSong.duration.inMilliseconds).clamp(0.0, 1.0);
              }
            }
          }
        }

        _updateNotificationMediaItem(currentSong);

        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error scanning phone music: $e');
    }
  }

  Future<void> importLocalMusicFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg'],
      allowMultiple: true,
    );
    if (result != null && result.files.isNotEmpty) {
      final colors = [
        const Color(0xFFFFDE00),
        const Color(0xFFFF0080),
        const Color(0xFF00FFFF),
        const Color(0xFF8A2BE2),
        const Color(0xFFFF3333),
      ];
      final newSongIds = <String>[];
      int i = 0;
      for (final f in result.files) {
        final path = f.path;
        if (path == null) continue;
        final name = f.name;
        final title = name.replaceAll(RegExp(r'\.(mp3|wav|m4a|aac|flac|ogg)$', caseSensitive: false), '');
        final id = 'local_${DateTime.now().millisecondsSinceEpoch}_$i';
        final storageKey = path;
        final playCount = _playCounts[storageKey] ?? 0;
        final isFavorite = _favoriteSongKeys.contains(storageKey);

        final newSong = Song(
          id: id,
          title: title,
          artist: 'Local Device Track',
          album: 'My Device Storage',
          duration: const Duration(minutes: 3, seconds: 30),
          coverColor: colors[i % colors.length],
          accentColor: colors[(i + 1) % colors.length],
          bpm: 120 + (i * 5) % 25,
          genre: 'Local Audio',
          localFilePath: path,
          isLocal: true,
          lyrics: _getLyricsForLocalFile(path, id),
          isFavorite: isFavorite,
          playCount: playCount,
        );
        _allSongs.insert(0, newSong);
        _invalidateMapsCache();
        newSongIds.add(id);
        i++;
      }

      final localPlIdx = _playlists.indexWhere((p) => p.id == 'local_pl');
      if (localPlIdx != -1) {
        _playlists[localPlIdx].songIds.insertAll(0, newSongIds);
      } else {
        _playlists.insert(
          0,
          Playlist(
            id: 'local_pl',
            name: 'LOCAL DEVICE MUSIC',
            description: 'Music files imported from your device storage.',
            coverColor: const Color(0xFFFFDE00),
            icon: Icons.folder_special,
            songIds: List.from(newSongIds),
          ),
        );
      }

      _savePlaylists();

      if (newSongIds.isNotEmpty) {
        final firstSong = _allSongs.firstWhere((s) => s.id == newSongIds.first);
        playSong(firstSong);
      }
      notifyListeners();
    }
  }

  void _setupIntentHandler() {
    _intentChannel.setMethodCallHandler((call) async {
      if (call.method == 'onNewIntent') {
        final String? path = call.arguments;
        if (path != null) {
          _handleExternalAudioFile(path);
        }
      }
    });
    

    Future.delayed(const Duration(milliseconds: 500), () async {
      try {
        final String? initialPath = await _intentChannel.invokeMethod('getInitialIntent');
        if (initialPath != null) {
          _handleExternalAudioFile(initialPath);
        }
      } catch (e) {
        debugPrint('Error getting initial intent: $e');
      }
    });
  }

  void _handleExternalAudioFile(String path) {
    if (path.isEmpty) return;
    

    int existingIdx = _allSongs.indexWhere((s) => s.localFilePath == path || s.localFilePath == path.replaceFirst('file://', ''));
    if (existingIdx != -1) {
      playSong(_allSongs[existingIdx]);
      return;
    }
    

    final String cleanPath = path.replaceFirst('file://', '');
    final name = cleanPath.split('/').last;
    final title = name.replaceAll(RegExp(r'\.(mp3|wav|m4a|aac|flac|ogg|m4b|flv|amr|3gp)$', caseSensitive: false), '');
    final id = 'external_${DateTime.now().millisecondsSinceEpoch}';
    
    final newSong = Song(
      id: id,
      title: title,
      artist: 'External Audio',
      album: 'Unknown Album',
      duration: const Duration(minutes: 0, seconds: 0),
      coverColor: const Color(0xFF00FFFF),
      accentColor: const Color(0xFFFF0080),
      bpm: 120,
      genre: 'External',
      localFilePath: cleanPath,
      isLocal: true,
      lyrics: _getLyricsForLocalFile(cleanPath, id),
    );
    
    _allSongs.insert(0, newSong);
    _invalidateMapsCache();
    playSong(newSong);
    notifyListeners();
  }


  void togglePlay() {
    if (currentSong.isLocal && currentSong.localFilePath != null) {
      if (!_audioPlayer.playing) {
        if (!_isSourceSet) {
          _playCurrentSongAudio(resumeFromSaved: true);
        } else {
          _audioPlayer.play();
        }
      } else {
        _audioPlayer.pause();
        _prefs?.setInt('last_played_position', _currentPosition.inMilliseconds);
      }
    } else {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _startPlaybackTicker();
      } else {
        _stopPlaybackTicker();
      }
    }
    _isPlaying = isPlaying;
    _updateNotificationMediaItem(currentSong);
    _updateWidget();
    notifyListeners();
  }

  void stopSong() {
    _isPlaying = false;
    _hasActivePlayback = false;
    _audioPlayer.stop();
    _stopPlaybackTicker();
    _audioHandler?.syncPlayingState(false);
    _updateWidget();
    notifyListeners();
  }

  void playSong(Song song, {List<Song>? queue, String? collectionTitle}) {
    _hasActivePlayback = true;
    _playingCollectionTitle = collectionTitle ?? 'ALL TRACKS';
    if (queue != null && queue.isNotEmpty) {
      _queue.clear();
      _queue.addAll(queue);
    }
    int idx = _queue.indexWhere((s) => s.id == song.id || (s.deviceId != null && s.deviceId == song.deviceId));
    if (idx != -1) {
      _currentIndex = idx;
    } else {
      if (_queue.isEmpty) {
        _queue.add(song);
        _currentIndex = 0;
      } else {
        _queue.insert(_currentIndex + 1, song);
        _currentIndex++;
      }
    }
    _addToHistory(song);
    _playCurrentSongAudio();
  }

  Future<void> _playLocalAudioFile(String path, {Duration? startPosition}) async {
    try {
      if (path.startsWith('content://') || path.startsWith('http://') || path.startsWith('https://')) {
        await _audioPlayer.setUrl(path);
      } else {
        await _audioPlayer.setFilePath(path);
      }
      if (startPosition != null) {
        await _audioPlayer.seek(startPosition);
      }
      await _audioPlayer.play();
    } catch (e) {
      debugPrint('Audio playback error for $path: $e');
    }
  }

  void _addToHistory(Song song) {
    _history.removeWhere((s) => s.id == song.id);
    _history.insert(0, song);
    if (_history.length > 30) _history.removeLast();
  }

  int _playbackRequestId = 0;

  Future<void> _playCurrentSongAudio({bool resumeFromSaved = false}) async {
    _isPlaying = true;
    _isSourceSet = true;
    if (!resumeFromSaved) {
      _progress = 0.0;
      _currentPosition = Duration.zero;
      _hasIncrementedPlayCount = false;
    }
    _prefs?.setString('last_played_song_id', currentSong.id);
    
    notifyListeners();

    final int requestId = ++_playbackRequestId;
    
    _updateNotificationMediaItem(currentSong);
    _updateWidget();
    
    if (currentSong.isLocal && currentSong.localFilePath != null) {
      _stopPlaybackTicker();
      if (requestId == _playbackRequestId) {
        await _playLocalAudioFile(currentSong.localFilePath!, startPosition: resumeFromSaved ? _currentPosition : null);
      }
    } else {
      _startPlaybackTicker();
    }
    
    Future.delayed(const Duration(milliseconds: 400), () {
      if (requestId == _playbackRequestId) {
        if (currentSong.lyrics.isEmpty && currentSong.deviceId != null) {
          fetchLyricsFromInternet(currentSong);
        }
      }
    });
  }

  void nextSong() {
    if (_queue.isEmpty) return;
    if (_isShuffle) {
      _currentIndex = math.Random().nextInt(_queue.length);
    } else {
      if (_currentIndex < _queue.length - 1) {
        _currentIndex++;
      } else if (_repeatMode == RepeatMode.all) {
        _currentIndex = 0;
      } else {
        _isPlaying = false;
        _progress = 0.0;
        _stopPlaybackTicker();
        _audioPlayer.stop();
        notifyListeners();
        return;
      }
    }
    _progress = 0.0;
    _currentPosition = Duration.zero;
    _hasIncrementedPlayCount = false;
    _addToHistory(currentSong);
    _playCurrentSongAudio();
    notifyListeners();
  }

  void prevSong() {
    if (_queue.isEmpty) return;
    if (_progress > 0.05) {
      _progress = 0.0;
      _currentPosition = Duration.zero;
    } else {
      if (_currentIndex > 0) {
        _currentIndex--;
      } else {
        _currentIndex = _queue.length - 1;
      }
      _progress = 0.0;
      _currentPosition = Duration.zero;
    }
    _playCurrentSongAudio();
    notifyListeners();
  }

  void seekTo(double val) {
    _progress = val.clamp(0.0, 1.0);
    int totalMs = currentSong.duration.inMilliseconds;
    _currentPosition = Duration(milliseconds: (totalMs * _progress).toInt());
    if (currentSong.isLocal) {
      try {
        _audioPlayer.seek(_currentPosition);
      } catch (e) {
        debugPrint('Seek error: $e');
      }
    }
    _audioHandler?.syncPlayingState(_isPlaying, position: _currentPosition);
    notifyListeners();
  }

  void seekBySeconds(int seconds) {
    int totalMs = currentSong.duration.inMilliseconds;
    int currentMs = _currentPosition.inMilliseconds + (seconds * 1000);
    currentMs = currentMs.clamp(0, totalMs);
    _currentPosition = Duration(milliseconds: currentMs);
    _progress = currentMs / totalMs;
    if (currentSong.isLocal) {
      try {
        _audioPlayer.seek(_currentPosition);
      } catch (e) {
        debugPrint('SeekBySeconds error: $e');
      }
    }
    _audioHandler?.syncPlayingState(_isPlaying, position: _currentPosition);
    notifyListeners();
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    _prefs?.setBool('shuffle_mode', _isShuffle);
    notifyListeners();
  }

  void toggleRepeat() {
    if (_repeatMode == RepeatMode.off) {
      _repeatMode = RepeatMode.all;
    } else if (_repeatMode == RepeatMode.all) {
      _repeatMode = RepeatMode.one;
    } else {
      _repeatMode = RepeatMode.off;
    }
    _prefs?.setInt('repeat_mode', _repeatMode.index);
    notifyListeners();
  }

  List<LyricsLine> _getLyricsForLocalFile(String filePath, String deviceIdStr) {
    final lrcString = _prefs?.getString('lyrics_$deviceIdStr');
    if (lrcString != null && lrcString.isNotEmpty) {
      return _parseLrc(lrcString);
    }
    
    try {
      if (filePath.isNotEmpty && !filePath.startsWith('http')) {
        final lastDot = filePath.lastIndexOf('.');
        if (lastDot != -1) {
          final lrcPath = '${filePath.substring(0, lastDot)}.lrc';
          final lrcFile = File(lrcPath);
          if (lrcFile.existsSync()) {
            return _parseLrc(lrcFile.readAsStringSync());
          }
        }
      }
    } catch (_) {}

    return [];
  }

  List<LyricsLine> _parseLrc(String content) {
    final List<LyricsLine> parsed = [];
    final regex = RegExp(r'\[(\d{2,}):(\d{2})(?:\.(\d{2,3}))?\](.*)');
    
    for (final line in content.split('\n')) {
      final match = regex.firstMatch(line);
      if (match != null) {
        final min = int.parse(match.group(1)!);
        final sec = int.parse(match.group(2)!);
        final msStr = match.group(3);
        int ms = 0;
        if (msStr != null) {
          ms = msStr.length == 2 ? int.parse(msStr) * 10 : int.parse(msStr);
        }
        
        final text = match.group(4)!.trim();
        parsed.add(LyricsLine(
          time: Duration(minutes: min, seconds: sec, milliseconds: ms),
          text: text.isEmpty ? '♪' : text,
        ));
      }
    }
    
      parsed.sort((a, b) => a.time.compareTo(b.time));
    return parsed;
  }

  Future<void> importLrcFile(Song song) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['lrc', 'txt'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final content = await file.readAsString();
        
        final parsedLyrics = _parseLrc(content);
        if (parsedLyrics.isNotEmpty) {
          song.lyrics = parsedLyrics;
          if (song.deviceId != null) {
            await _prefs?.setString('lyrics_${song.deviceId}', content);
          }
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error importing lyrics: $e');
    }
  }

  bool _isFetchingLyrics = false;
  bool get isFetchingLyrics => _isFetchingLyrics;
  
  final Set<int> _lyricsNotFoundDeviceIds = {};

  Future<void> fetchLyricsFromInternet(Song song) async {
    if (song.deviceId == null) return;
    if (_lyricsNotFoundDeviceIds.contains(song.deviceId!)) return;
    if (_isFetchingLyrics) return;

    final cachedLyrics = _prefs?.getString('lyrics_${song.deviceId}');
    if (cachedLyrics != null && cachedLyrics.isNotEmpty) {
      song.lyrics = _parseLrc(cachedLyrics);
      notifyListeners();
      return;
    }

    _isFetchingLyrics = true;
    notifyListeners();

    try {
      final cleanTitle = song.title.replaceAll(RegExp(r'\[.*?\]|\(.*?\)|official|video|audio|lyric|remix', caseSensitive: false), '').trim();
      final cleanArtist = song.artist.toLowerCase().replaceAll('unknown', '').trim();
      
      final qTitle = cleanTitle;
      final qArtist = cleanArtist == 'phone artist' || cleanArtist == 'unknown' ? '' : cleanArtist;
      final q = '$qTitle $qArtist'.trim();
      
      final url = Uri.parse('https://lrclib.net/api/search').replace(
        queryParameters: {'q': q},
      );

      final response = await http.get(url).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final List<dynamic> dataList = jsonDecode(response.body) as List<dynamic>;
        
        String? bestSynced;
        String? bestPlain;
        
        for (var item in dataList) {
          if (item['syncedLyrics'] != null && item['syncedLyrics'].toString().isNotEmpty) {
            bestSynced = item['syncedLyrics'];
            break;
          }
          if (bestPlain == null && item['plainLyrics'] != null && item['plainLyrics'].toString().isNotEmpty) {
            bestPlain = item['plainLyrics'];
          }
        }

        if (bestSynced != null) {
          song.lyrics = _parseLrc(bestSynced);
          await _prefs?.setString('lyrics_${song.deviceId}', bestSynced);
        } else if (bestPlain != null) {
          final lines = bestPlain.split('\n');
          song.lyrics = List.generate(lines.length, (i) => LyricsLine(
            time: Duration(seconds: i * 5),
            text: lines[i].trim(),
          ));
        } else {
          _lyricsNotFoundDeviceIds.add(song.deviceId!);
        }
      } else if (response.statusCode == 404) {
        _lyricsNotFoundDeviceIds.add(song.deviceId!);
      }

    } catch (e) {
      debugPrint('Error fetching lyrics: $e');
    }

    _isFetchingLyrics = false;
    notifyListeners();
  }


  void setVolume(double val) {
    _volume = val.clamp(0.0, 1.0);
    final int systemVol = (_volume * _maxSystemVolume).round();
    _audioChannel.invokeMethod('setSystemVolume', {'volume': systemVol});
    notifyListeners();
  }

  void toggleFavorite(Song song) {
    song.isFavorite = !song.isFavorite;
    final key = _getSongStorageKey(song);
    if (song.isFavorite) {
      _favoriteSongKeys.add(key);
    } else {
      _favoriteSongKeys.remove(key);
    }
    _saveFavorites();
    notifyListeners();
  }

  void applyEqPreset(String name, List<double> gains) {
    activeEqPresetName = name;
    eqBands = List.from(gains);
    for (int i = 0; i < eqBands.length; i++) {
      _eqChannel.invokeMethod('setEqBand', {'index': i, 'gain': eqBands[i]});
    }
    notifyListeners();
  }

  void setEqBand(int index, double gain) {
    if (index >= 0 && index < eqBands.length) {
      eqBands[index] = gain;
      activeEqPresetName = 'Custom Vox EQ';
      _eqChannel.invokeMethod('setEqBand', {'index': index, 'gain': gain});
      notifyListeners();
    }
  }

  void setReverb(double level) {
    reverbLevel = level.clamp(0.0, 1.0);
    int preset = (reverbLevel * 6).round();
    _eqChannel.invokeMethod('setReverb', {'preset': preset});
    notifyListeners();
  }

  void setSurround(double level) {
    surroundLevel = level.clamp(0.0, 1.0);
    _eqChannel.invokeMethod('setSurround', {'strength': surroundLevel});
    notifyListeners();
  }

  void toggleEq() {
    isEqEnabled = !isEqEnabled;
    _eqChannel.invokeMethod('setEqEnabled', {'enabled': isEqEnabled});
    notifyListeners();
  }

  void resetEq() {
    applyEqPreset('Flat Studio', [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]);
    setReverb(0.0);
    setSurround(0.0);
  }

  Map<String, int> _playCounts = {};
  Set<String> _favoriteSongKeys = {};

  String _getSongStorageKey(Song song) {
    if (song.localFilePath != null && song.localFilePath!.isNotEmpty) {
      return song.localFilePath!;
    }
    if (song.deviceId != null) {
      return 'device_${song.deviceId}';
    }
    return song.id;
  }

  void _loadPersistedSongData() {
    if (_prefs == null) return;
    try {
      final playCountsStr = _prefs!.getString('song_play_counts');
      if (playCountsStr != null && playCountsStr.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(playCountsStr);
        _playCounts = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
      final favsList = _prefs!.getStringList('user_favorites');
      if (favsList != null) {
        _favoriteSongKeys = favsList.toSet();
      }
    } catch (e) {
      debugPrint('Error loading persisted song data: $e');
    }
  }

  void _savePlayCounts() {
    if (_prefs == null) return;
    try {
      _prefs!.setString('song_play_counts', jsonEncode(_playCounts));
    } catch (e) {
      debugPrint('Error saving play counts: $e');
    }
  }

  void _saveFavorites() {
    if (_prefs == null) return;
    try {
      _prefs!.setStringList('user_favorites', _favoriteSongKeys.toList());
    } catch (e) {
      debugPrint('Error saving favorites: $e');
    }
  }

  void _savePlaylists() {
    if (_prefs == null) return;
    final jsonList = _playlists.map((p) => p.toJson()).toList();
    _prefs!.setString('user_playlists', jsonEncode(jsonList));
  }

  void _loadPlaylists() {
    if (_prefs == null) return;
    final jsonStr = _prefs!.getString('user_playlists');
    if (jsonStr != null) {
      try {
        final List<dynamic> jsonList = jsonDecode(jsonStr);
        _playlists = jsonList.map((e) => Playlist.fromJson(e)).toList();
      } catch (e) {
        debugPrint('Error loading playlists: $e');
      }
    }
  }

  void createPlaylist(String name, String description, Color color, IconData icon) {
    final newId = 'p_${DateTime.now().millisecondsSinceEpoch}';
    _playlists.add(
      Playlist(
        id: newId,
        name: name,
        description: description,
        coverColor: color,
        icon: icon,
        songIds: [],
      ),
    );
    _savePlaylists();
    notifyListeners();
  }

  void deletePlaylist(String playlistId) {
    _playlists.removeWhere((p) => p.id == playlistId);
    _savePlaylists();
    notifyListeners();
  }

  void addSongToPlaylist(String playlistId, String songId) {
    final playlist = _playlists.firstWhere((p) => p.id == playlistId);
    if (!playlist.songIds.contains(songId)) {
      playlist.songIds.add(songId);
      _savePlaylists();
      notifyListeners();
    }
  }

  void removeSongFromPlaylist(String playlistId, String songId) {
    final playlist = _playlists.firstWhere((p) => p.id == playlistId);
    playlist.songIds.remove(songId);
    _savePlaylists();
    notifyListeners();
  }

  void addSongToNextInQueue(Song song) {
    _queue.insert(_currentIndex + 1, song);
    notifyListeners();
  }

  void addSongToQueueEnd(Song song) {
    _queue.add(song);
    notifyListeners();
  }

  void removeSongFromQueue(int index) {
    if (index == _currentIndex && _queue.length == 1) {
      _isPlaying = false;
      _stopPlaybackTicker();
    }
    if (index < _currentIndex) {
      _currentIndex--;
    }
    _queue.removeAt(index);
    notifyListeners();
  }

  void reorderQueue(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, item);

    if (oldIndex == _currentIndex) {
      _currentIndex = newIndex;
    } else if (oldIndex < _currentIndex && newIndex >= _currentIndex) {
      _currentIndex--;
    } else if (oldIndex > _currentIndex && newIndex <= _currentIndex) {
      _currentIndex++;
    }
    notifyListeners();
  }

  void clearQueue() {
    final current = currentSong;
    _queue = [current];
    _currentIndex = 0;
    notifyListeners();
  }

  void startSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    _sleepMinutesRemaining = minutes;
    notifyListeners();

    _sleepTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _sleepMinutesRemaining--;
      if (_sleepMinutesRemaining <= 0) {
        _sleepTimer?.cancel();
        _sleepTimer = null;
        stopSong();
      }
      notifyListeners();
    });
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepMinutesRemaining = 0;
    notifyListeners();
  }

  void _startPlaybackTicker() {
    _playbackTimer?.cancel();
    _playbackTimer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (!_isPlaying) return;
      int totalMs = currentSong.duration.inMilliseconds;
      int deltaMs = 200;
      int newMs = _currentPosition.inMilliseconds + deltaMs;

      if (newMs >= totalMs) {
        if (_repeatMode == RepeatMode.one) {
          _currentPosition = Duration.zero;
          _progress = 0.0;
        } else {
          nextSong();
        }
      } else {
        _currentPosition = Duration(milliseconds: newMs);
        _progress = newMs / totalMs;
      }
      positionNotifier.value = PositionData(_currentPosition, _progress);
    });
  }

  void _stopPlaybackTicker() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
  }

  Future<void> _updateNotificationMediaItem(Song song) async {
    String? artUriStr;
    if (song.deviceId != null) {
      artUriStr = 'content://media/external/audio/media/${song.deviceId}/albumart';
    }

    _audioHandler?.setCurrentMediaItem(
      id: song.id,
      title: song.title,
      artist: song.artist,
      album: song.album,
      duration: song.duration,
      artUri: artUriStr,
    );
    _audioHandler?.syncPlayingState(isPlaying, position: _currentPosition);
  }

  Future<bool> deleteSong(Song song) async {
    try {
      if (song.localFilePath != null && song.localFilePath!.isNotEmpty) {
        final bool deleted = await const MethodChannel('com.vox.music/ringtone').invokeMethod('deleteSong', {'path': song.localFilePath});
        if (!deleted) {
          return false;
        }
      }
      _allSongs.removeWhere((s) => s.id == song.id);
      _invalidateMapsCache();
      
      for (var pl in _playlists) {
        pl.songIds.remove(song.id);
      }
      
      if (_queue.isNotEmpty && currentSong.id == song.id) {
        if (_queue.length > 1) {
          nextSong();
        } else {
          stopSong();
        }
      }
      
      _queue.removeWhere((s) => s.id == song.id);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting song: $e');
      return false;
    }
  }

  Future<bool> deleteSongs(List<Song> songs) async {
    try {
      final paths = songs.map((s) => s.localFilePath).where((p) => p != null && p.isNotEmpty).cast<String>().toList();
      if (paths.isNotEmpty) {
        final bool deleted = await const MethodChannel('com.vox.music/ringtone').invokeMethod('deleteSongs', {'paths': paths});
        if (!deleted) {
          return false;
        }
      }
      
      final songIds = songs.map((s) => s.id).toSet();
      _allSongs.removeWhere((s) => songIds.contains(s.id));
      _invalidateMapsCache();
      
      for (var pl in _playlists) {
        pl.songIds.removeWhere((id) => songIds.contains(id));
      }
      
      if (_queue.isNotEmpty && songIds.contains(currentSong.id)) {
        if (_queue.where((s) => !songIds.contains(s.id)).isNotEmpty) {
          nextSong();
        } else {
          stopSong();
        }
      }
      
      _queue.removeWhere((s) => songIds.contains(s.id));
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error bulk deleting songs: $e');
      return false;
    }
  }

  Future<bool> updateSongTags(
    Song song,
    String newTitle,
    String newArtist,
    String newAlbum,
    String? newAlbumArtist,
    String? newGenre,
    int? newYear,
    int? newTrackNumber,
    Uint8List? newCoverArtBytes,
  ) async {
    try {
      if (song.localFilePath != null && song.localFilePath!.isNotEmpty) {
        final bool canWrite = await const MethodChannel('com.vox.music/ringtone').invokeMethod('requestWritePermission', {'path': song.localFilePath});
        if (!canWrite) return false;

        final currentTag = await AudioTags.read(song.localFilePath!);
        List<Picture> pictures = currentTag?.pictures ?? [];
        if (newCoverArtBytes != null) {
          pictures = [
            Picture(
              pictureType: PictureType.coverFront,
              bytes: newCoverArtBytes,
            )
          ];
        }

        final tag = Tag(
          title: newTitle,
          trackArtist: newArtist,
          album: newAlbum,
          albumArtist: newAlbumArtist,
          genre: newGenre,
          year: newYear,
          trackNumber: newTrackNumber,
          pictures: pictures,
        );
        await AudioTags.write(song.localFilePath!, tag);
        
        song.title = newTitle;
        song.artist = newArtist;
        song.album = newAlbum;
        if (newGenre != null) song.genre = newGenre;
        song.albumArtist = newAlbumArtist;
        song.year = newYear;
        song.trackNumber = newTrackNumber;
        
        await const MethodChannel('com.vox.music/ringtone').invokeMethod('scanMedia', {'path': song.localFilePath});
        
        if (song.deviceId != null) {
          if (newCoverArtBytes != null) {
            CachedArtworkWidget.cache.removeWhere((k, v) => k.startsWith('${song.deviceId!}_'));
            CachedArtworkWidget.cache['${song.deviceId!}_800'] = newCoverArtBytes;
            CachedArtworkWidget.cache['${song.deviceId!}_150'] = newCoverArtBytes;
          } else if (pictures.isNotEmpty) {
            CachedArtworkWidget.cache.removeWhere((k, v) => k.startsWith('${song.deviceId!}_'));
            CachedArtworkWidget.cache['${song.deviceId!}_800'] = pictures.first.bytes;
            CachedArtworkWidget.cache['${song.deviceId!}_150'] = pictures.first.bytes;
          }
          song.artVersion++;
        }
        
        notifyListeners();
        
        if (currentSong.id == song.id) {
          _updateNotificationMediaItem(song);
        }
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error updating tags: $e');
      return false;
    }
  }

  void toggleSelectionMode() {
    _isSelectionMode = !_isSelectionMode;
    if (!_isSelectionMode) {
      _selectedSongIds.clear();
    }
    notifyListeners();
  }

  void toggleSongSelection(String id) {
    if (_selectedSongIds.contains(id)) {
      _selectedSongIds.remove(id);
      if (_selectedSongIds.isEmpty) {
        _isSelectionMode = false;
      }
    } else {
      _selectedSongIds.add(id);
      _isSelectionMode = true;
    }
    notifyListeners();
  }

  void clearSelection() {
    _selectedSongIds.clear();
    _isSelectionMode = false;
    notifyListeners();
  }

  void selectAll(List<String> ids) {
    _selectedSongIds.addAll(ids);
    _isSelectionMode = true;
    notifyListeners();
  }

  Future<void> _updateWidget() async {
    if (_queue.isEmpty) return;
    try {
      debugPrint('VoxWidget: _updateWidget called for ${currentSong.title}, isPlaying=$isPlaying');
      await HomeWidget.saveWidgetData<String>('title', currentSong.title);
      await HomeWidget.saveWidgetData<String>('artist', currentSong.artist);
      await HomeWidget.saveWidgetData<bool>('isPlaying', isPlaying);
      await HomeWidget.saveWidgetData<bool>('isFavorite', currentSong.isFavorite);
      await HomeWidget.saveWidgetData<int>('songId', currentSong.deviceId ?? int.tryParse(currentSong.id) ?? 0);
      await HomeWidget.saveWidgetData<int>('sortType', _sortType.index);

      final sortedIndex = _allSongs.indexWhere(
        (s) => s.id == currentSong.id || (s.deviceId != null && currentSong.deviceId != null && s.deviceId == currentSong.deviceId),
      );
      await HomeWidget.saveWidgetData<int>('currentSongIndex', sortedIndex >= 0 ? sortedIndex : 0);
      
      int progressPercent = 0;
      if (currentSong.duration.inMilliseconds > 0) {
        progressPercent = ((currentPosition.inMilliseconds / currentSong.duration.inMilliseconds) * 100).clamp(0, 100).toInt();
      }
      await HomeWidget.saveWidgetData<int>('progress', progressPercent);
      await HomeWidget.updateWidget(name: 'ListWidgetProvider');
      await HomeWidget.updateWidget(name: 'SimpleWidgetProvider');
      debugPrint('VoxWidget: _updateWidget completed successfully');
    } catch (e) {
      debugPrint('VoxWidget: Error updating widget: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _playbackTimer?.cancel();
    _sleepTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
