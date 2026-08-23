import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Audio handler that bridges audioplayers with the system media session.
/// This enables:
/// 1. Notification media controls (play/pause/next/prev)
/// 2. Lock screen controls
/// 3. Foreground service (music keeps playing when app is removed from recents)
/// 4. Media button support (headphones, Bluetooth, etc.)
class MyAudioHandler extends BaseAudioHandler with SeekHandler {
  static const MediaControl customStopControl = MediaControl(
    androidIcon: 'drawable/ic_notification_close',
    label: 'Close',
    action: MediaAction.stop,
  );

  AudioPlayer? _audioPlayer;
  Duration _lastPosition = Duration.zero;
  bool _isPlaying = false;

  VoidCallback? onPlayRequest;
  VoidCallback? onPauseRequest;
  VoidCallback? onNextRequest;
  VoidCallback? onPrevRequest;
  VoidCallback? onStopRequest;
  void Function(Duration)? onSeekRequest;
  void Function(String)? onPlayFromMediaIdRequest;
  void Function(String)? onFavoriteToggleRequest;

  MyAudioHandler();

  void attachAudioPlayer(AudioPlayer player) {
    _audioPlayer = player;
  }

  void setCurrentMediaItem({
    required String id,
    required String title,
    required String artist,
    required String album,
    required Duration duration,
    String? artUri,
  }) {
    final item = MediaItem(
      id: id.isNotEmpty ? id : title,
      title: title,
      artist: artist,
      album: album,
      duration: duration,
      artUri: artUri != null ? Uri.parse(artUri) : null,
    );
    mediaItem.add(item);
  }

  void syncPlayingState(
    bool isPlaying, {
    Duration? position,
    AudioServiceRepeatMode repeatMode = AudioServiceRepeatMode.none,
    AudioServiceShuffleMode shuffleMode = AudioServiceShuffleMode.none,
  }) {
    _isPlaying = isPlaying;
    if (position != null) {
      _lastPosition = position;
    }
    
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (isPlaying) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        customStopControl,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.play,
        MediaAction.pause,
        MediaAction.playPause,
        MediaAction.stop,
        MediaAction.skipToNext,
        MediaAction.skipToPrevious,
        MediaAction.fastForward,
        MediaAction.rewind,
        MediaAction.setRepeatMode,
        MediaAction.setShuffleMode,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: AudioProcessingState.ready,
      playing: isPlaying,
      updatePosition: _lastPosition,
      speed: 1.0,
      repeatMode: repeatMode,
      shuffleMode: shuffleMode,
    ));
  }

  Future<String?> _consumePendingWidgetData(String key) async {
    try {
      final value = await HomeWidget.getWidgetData<String>(key);
      if (value != null && value.isNotEmpty) {
        await HomeWidget.saveWidgetData<String?>(key, null);
        return value;
      }
    } catch (e) {
      debugPrint('Error checking pending widget data ($key): $e');
    }
    return null;
  }

  Future<bool> _handlePendingWidgetSong() async {
    final pendingFavId = await _consumePendingWidgetData('pending_widget_favorite_id');
    if (pendingFavId != null) {
      onFavoriteToggleRequest?.call(pendingFavId);
      return true;
    }

    final pendingSongId = await _consumePendingWidgetData('pending_widget_song_id');
    if (pendingSongId != null) {
      onPlayFromMediaIdRequest?.call(pendingSongId);
      return true;
    }
    return false;
  }

  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    switch (button) {
      case MediaButton.media:
        if (_isPlaying) {
          await pause();
        } else {
          await play();
        }
        break;
      case MediaButton.next:
        await skipToNext();
        break;
      case MediaButton.previous:
        await skipToPrevious();
        break;
    }
  }

  @override
  Future<void> play() async {
    if (await _handlePendingWidgetSong()) return;
    onPlayRequest?.call();
  }

  @override
  Future<void> pause() async {
    if (await _handlePendingWidgetSong()) return;
    onPauseRequest?.call();
  }

  @override
  Future<void> stop() async {
    onStopRequest?.call();
    await super.stop();
  }

  @override
  Future<void> skipToNext() async {
    if (await _handlePendingWidgetSong()) return;
    onNextRequest?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    if (await _handlePendingWidgetSong()) return;
    onPrevRequest?.call();
  }

  @override
  Future<void> fastForward([Duration interval = const Duration(seconds: 10)]) async {
    final target = _lastPosition + interval;
    await seek(target);
  }

  @override
  Future<void> rewind([Duration interval = const Duration(seconds: 10)]) async {
    final target = _lastPosition - interval;
    await seek(target < Duration.zero ? Duration.zero : target);
  }

  @override
  Future<void> seek(Duration position) async {
    if (onSeekRequest != null) {
      onSeekRequest!(position);
    } else {
      await _audioPlayer?.seek(position);
    }
    _lastPosition = position;
    syncPlayingState(_isPlaying, position: position);
  }

  @override
  Future<void> playFromMediaId(String mediaId, [Map<String, dynamic>? extras]) async {
    onPlayFromMediaIdRequest?.call(mediaId);
  }

  @override
  Future<void> onTaskRemoved() async {
    if (!playbackState.value.playing) {
      await stop();
    }
  }
}
