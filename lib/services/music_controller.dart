import 'dart:async';
import 'dart:io' show Platform, File, Directory;
import 'dart:math' as math;
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:audiotags/audiotags.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/song_model.dart';
import '../theme/Vox_theme.dart';
import 'audio_handler.dart';
import 'package:flutter/services.dart';
import '../widgets/Vox_widgets.dart';

enum RepeatMode { off, all, one }

class MusicController extends ChangeNotifier {
  static const _ringtoneChannel = MethodChannel('com.vox.music/ringtone');
  static const _eqChannel = MethodChannel('com.vox.music/eq');
  static const _audioChannel = MethodChannel('com.Vox.player/audio_devices');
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
  final AudioPlayer _audioPlayer = AudioPlayer();
  SharedPreferences? _prefs;

  MyAudioHandler? _audioHandler;
  
  void setAudioHandler(MyAudioHandler handler) {
    _audioHandler = handler;
    handler.attachAudioPlayer(_audioPlayer);
    handler.onPlayRequest = () {
      if (!_isPlaying) togglePlay();
    };
    handler.onPauseRequest = () {
      if (_isPlaying) togglePlay();
    };
    handler.onNextRequest = nextSong;
    handler.onPrevRequest = prevSong;
    handler.onStopRequest = stopSong;
    handler.onSeekRequest = (position) {
      seekTo(position.inMilliseconds / currentSong.duration.inMilliseconds);
    };
    _updateNotificationMediaItem(currentSong);
  }

  int _currentPaletteIndex = 0;
  ThemePalette get currentPalette => VoxTheme.palettes[_currentPaletteIndex];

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

  List<Song> get allSongs => _allSongs;
  List<Playlist> get playlists => _playlists;
  List<Song> get queue => _queue;
  List<Song> get history => _history;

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
  bool get isPlaying => _isPlaying;

  double _progress = 0.0;
  double get progress => _progress;

  Duration _currentPosition = Duration.zero;
  Duration get currentPosition => _currentPosition;

  double _volume = 0.85;
  double get volume => _volume;

  Future<void> loadSystemVolume() async {
    try {
      final result = await _audioChannel.invokeMethod('getSystemVolume');
      if (result != null) {
        final current = (result['current'] as int?) ?? 0;
        final max = (result['max'] as int?) ?? 15;
        _maxSystemVolume = max;
        _volume = (current / max).clamp(0.0, 1.0);
        notifyListeners();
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

  Timer? _playbackTimer;

  MusicController() {
    _allSongs = [];
    _playlists = [];
    _queue = [];
    _currentIndex = 0;

    _audioPlayer.setAudioContext(
      AudioContext(
        android: AudioContextAndroid(
          isSpeakerphoneOn: true,
          stayAwake: true,
          contentType: AndroidContentType.music,
          usageType: AndroidUsageType.media,
          audioFocus: AndroidAudioFocus.gain,
        ),
      ),
    );

    int lastNotifyTime = 0;
    _audioPlayer.onPositionChanged.listen((pos) {
      if (currentSong.isLocal) {
        _currentPosition = pos;
        int total = currentSong.duration.inMilliseconds;
        if (total > 0) {
          _progress = (pos.inMilliseconds / total).clamp(0.0, 1.0);
          
          if (_progress >= 0.6 && !_hasIncrementedPlayCount) {
            currentSong.playCount++;
            _hasIncrementedPlayCount = true;
          }
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - lastNotifyTime > 200) {
          lastNotifyTime = now;
          notifyListeners();
        }
      }
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      if (_repeatMode == RepeatMode.one) {
        _progress = 0.0;
        _currentPosition = Duration.zero;
        _playCurrentSongAudio();
        notifyListeners();
      } else {
        nextSong();
      }
    });
  }

  Future<void> initPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    
    // Load theme
    if (_prefs!.containsKey('theme_palette')) {
      _currentPaletteIndex = _prefs!.getInt('theme_palette') ?? 0;
    }
    
    // Load active tabs
    if (_prefs!.containsKey('active_tabs')) {
      final tabs = _prefs!.getStringList('active_tabs');
      if (tabs != null && tabs.isNotEmpty) {
        // filter out any invalid or removed tabs like 'queue'
        final validTabs = tabs.where((t) => t != 'queue').toList();
        if (validTabs.isNotEmpty) {
          _activeTabs = validTabs;
        }
      }
    }
    
    // Load min audio duration
    if (_prefs!.containsKey('min_audio_duration')) {
      minAudioDurationSeconds = _prefs!.getInt('min_audio_duration') ?? 30;
    }
    
    _loadPlaylists();
    
    notifyListeners();
  }

  Future<void> setMinAudioDuration(int seconds) async {
    minAudioDurationSeconds = seconds;
    await _prefs?.setInt('min_audio_duration', seconds);
    notifyListeners();
    // Rescan music immediately with new filter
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
      bool permissionOK = await audioQuery.permissionsStatus();
      if (!permissionOK) {
        permissionOK = await audioQuery.permissionsRequest();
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

        _allSongs.clear();
        final phoneSongIds = <String>[];

        for (int i = 0; i < songs.length; i++) {
          final item = songs[i];
          
          // Filter by min duration
          final int durationMs = item.duration ?? 0;
          if (durationMs > 0 && durationMs < (minAudioDurationSeconds * 1000)) {
            continue;
          }

          final filePath = item.data.isNotEmpty ? item.data : (item.uri ?? '');
          if (filePath.isEmpty) continue;

          final id = 'phone_${item.id}_$i';
          final newSong = Song(
            id: id,
            deviceId: item.id,
            title: item.title.toUpperCase(),
            artist: item.artist ?? 'Phone Artist',
            album: item.album ?? 'Phone Album',
            duration: Duration(milliseconds: item.duration ?? 210000),
            coverColor: colors[i % colors.length],
            accentColor: colors[(i + 1) % colors.length],
            bpm: 120,
            genre: item.genre != null && item.genre!.isNotEmpty ? item.genre! : 'Unknown Genre',
            dateAdded: item.dateAdded,
            localFilePath: filePath,
            isLocal: true,
            lyrics: _getLyricsForLocalFile(filePath, item.id.toString()),
          );
          _allSongs.add(newSong);
          _invalidateMapsCache();
          phoneSongIds.add(id);
        }

        _queue = List.from(_allSongs);
        _currentIndex = 0;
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
        final newSong = Song(
          id: id,
          title: title.toUpperCase(),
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


  void togglePlay() {
    _isPlaying = !_isPlaying;
    if (currentSong.isLocal && currentSong.localFilePath != null) {
      if (_isPlaying) {
        _audioPlayer.resume();
      } else {
        _audioPlayer.pause();
      }
    } else {
      if (_isPlaying) {
        _startPlaybackTicker();
      } else {
        _stopPlaybackTicker();
      }
    }
    _updateNotificationMediaItem(currentSong);
    notifyListeners();
  }

  void stopSong() {
    _isPlaying = false;
    _hasActivePlayback = false;
    _audioPlayer.stop();
    _stopPlaybackTicker();
    _audioHandler?.syncPlayingState(false);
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
      _queue.insert(_currentIndex + 1, song);
      _currentIndex++;
    }
    _addToHistory(song);
    _playCurrentSongAudio();
  }

  Future<void> _playLocalAudioFile(String path) async {
    try {
      await _audioPlayer.stop();
      if (path.startsWith('content://') || path.startsWith('http://') || path.startsWith('https://')) {
        await _audioPlayer.play(UrlSource(path));
      } else {
        await _audioPlayer.play(DeviceFileSource(path));
      }
    } catch (e) {
      debugPrint('Primary audio playback error for $path: $e');
      try {
        await _audioPlayer.play(UrlSource(path));
      } catch (e2) {
        debugPrint('Fallback audio playback error for $path: $e2');
      }
    }
  }

  void _addToHistory(Song song) {
    _history.removeWhere((s) => s.id == song.id);
    _history.insert(0, song);
    if (_history.length > 30) _history.removeLast();
  }

  void _playCurrentSongAudio() {
    _isPlaying = true;
    _progress = 0.0;
    _currentPosition = Duration.zero;
    _hasIncrementedPlayCount = false;
    _audioPlayer.stop();
    if (currentSong.isLocal && currentSong.localFilePath != null) {
      _stopPlaybackTicker();
      _playLocalAudioFile(currentSong.localFilePath!);
    } else {
      _startPlaybackTicker();
    }
    _updateNotificationMediaItem(currentSong);
    
    if (currentSong.lyrics.isEmpty && currentSong.deviceId != null) {
      fetchLyricsFromInternet(currentSong);
    }

    notifyListeners();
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
      _audioPlayer.seek(_currentPosition);
    }
    notifyListeners();
  }

  void seekBySeconds(int seconds) {
    int totalMs = currentSong.duration.inMilliseconds;
    int currentMs = _currentPosition.inMilliseconds + (seconds * 1000);
    currentMs = currentMs.clamp(0, totalMs);
    _currentPosition = Duration(milliseconds: currentMs);
    _progress = currentMs / totalMs;
    if (currentSong.isLocal) {
      _audioPlayer.seek(_currentPosition);
    }
    notifyListeners();
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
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
          final lrcPath = filePath.substring(0, lastDot) + '.lrc';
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

  Future<void> fetchLyricsFromInternet(Song song) async {
    if (song.deviceId == null) return;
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
        final List<dynamic> dataList = jsonDecode(response.body);
        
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
        }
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
        name: name.toUpperCase(),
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
      notifyListeners();
    });
  }

  void _stopPlaybackTicker() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
  }

  Future<void> _updateNotificationMediaItem(Song song) async {
    String? artUriStr;
    if (song.deviceId != null) {
      try {
        Uint8List? bytes = CachedArtworkWidget.cache[song.deviceId!];
        if (bytes == null && song.localFilePath != null) {
          try {
            final tag = await AudioTags.read(song.localFilePath!);
            if (tag != null && tag.pictures.isNotEmpty) {
              bytes = tag.pictures.first.bytes;
            }
          } catch (_) {}
        }
        if (bytes == null) {
          bytes = await OnAudioQuery().queryArtwork(
            song.deviceId!,
            ArtworkType.AUDIO,
            format: ArtworkFormat.JPEG,
            size: 400,
            quality: 90,
          );
        }
        if (bytes != null && bytes.isNotEmpty) {
          final file = File('${Directory.systemTemp.path}/cover_${song.deviceId}_${song.artVersion}.jpg');
          await file.writeAsBytes(bytes);
          artUriStr = Uri.file(file.path).toString();
        }
      } catch (e) {
        debugPrint('Error loading cover art for notification: $e');
      }
    }

    _audioHandler?.setCurrentMediaItem(
      id: song.id,
      title: song.title,
      artist: song.artist,
      album: song.album,
      duration: song.duration,
      artUri: artUriStr,
    );
    _audioHandler?.syncPlayingState(_isPlaying, position: _currentPosition);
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
            CachedArtworkWidget.cache[song.deviceId!] = newCoverArtBytes;
          } else if (pictures.isNotEmpty) {
            CachedArtworkWidget.cache[song.deviceId!] = pictures.first.bytes;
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

  void dispose() {
    _playbackTimer?.cancel();
    _sleepTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
