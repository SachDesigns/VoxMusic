import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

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
  StreamSubscription? _positionSub;
  StreamSubscription? _stateSub;
  Duration _lastPosition = Duration.zero;

  VoidCallback? onPlayRequest;
  VoidCallback? onPauseRequest;
  VoidCallback? onNextRequest;
  VoidCallback? onPrevRequest;
  VoidCallback? onStopRequest;
  void Function(Duration)? onSeekRequest;

  MyAudioHandler();

  /// Attach the AudioPlayer instance from MusicController so we share the same player
  void attachAudioPlayer(AudioPlayer player) {
    _positionSub?.cancel();
    _stateSub?.cancel();

    _audioPlayer = player;

    _positionSub = player.onPositionChanged.listen((position) {
      _lastPosition = position;
      _broadcastPlaybackState(position: position);
    });

    _stateSub = player.onPlayerStateChanged.listen((state) {
      _broadcastPlaybackState();
    });
  }

  /// Update the media item shown in notification (song title, artist, duration, etc.)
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

  /// Broadcast current playback state to the system (notification, lock screen, etc.)
  void _broadcastPlaybackState({Duration? position}) {
    final playerState = _audioPlayer?.state;
    final isPlaying = playerState == PlayerState.playing;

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
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: AudioProcessingState.ready,
      playing: isPlaying,
      updatePosition: position ?? _lastPosition,
      speed: 1.0,
    ));
  }

  /// Sync the playing state from MusicController (when UI triggers play)
  void syncPlayingState(bool isPlaying, {Duration? position}) {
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
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: AudioProcessingState.ready,
      playing: isPlaying,
      updatePosition: position ?? Duration.zero,
      speed: 1.0,
    ));
  }


  @override
  Future<void> play() async {
    onPlayRequest?.call();
  }

  @override
  Future<void> pause() async {
    onPauseRequest?.call();
  }

  @override
  Future<void> stop() async {
    onStopRequest?.call();
    await super.stop();
  }

  @override
  Future<void> skipToNext() async {
    onNextRequest?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    onPrevRequest?.call();
  }

  @override
  Future<void> seek(Duration position) async {
    if (onSeekRequest != null) {
      onSeekRequest!(position);
    } else {
      await _audioPlayer?.seek(position);
    }
    _broadcastPlaybackState(position: position);
  }

  @override
  Future<void> onTaskRemoved() async {
    if (!playbackState.value.playing) {
      await stop();
    }
  }
}
