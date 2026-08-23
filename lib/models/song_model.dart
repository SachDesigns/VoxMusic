import 'package:flutter/material.dart';

class LyricsLine {
  final Duration time;
  final String text;

  const LyricsLine({required this.time, required this.text});
}

class Song {
  final String id;
  final int? deviceId;
  String title;
  String artist;
  String album;
  final Duration duration;
  final Color coverColor;
  final Color accentColor;
  final int bpm;
  String genre;
  String? albumArtist;
  int? year;
  int? trackNumber;
  int? dateAdded;
  int? dateModified;
  final String? audioUrl;
  final String? localFilePath;
  final bool isLocal;
  List<LyricsLine> lyrics;
  bool isFavorite;
  int playCount;
  int artVersion;
  String? composer;
  int? fileSize;
  String? fileExtension;

  Song({
    required this.id,
    this.deviceId,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.coverColor,
    required this.accentColor,
    required this.bpm,
    required this.genre,
    this.albumArtist,
    this.year,
    this.trackNumber,
    this.dateAdded,
    this.dateModified,
    this.audioUrl,
    this.localFilePath,
    this.isLocal = false,
    required this.lyrics,
    this.isFavorite = false,
    this.playCount = 0,
    this.artVersion = 0,
    this.composer,
    this.fileSize,
    this.fileExtension,
  });
}

class Playlist {
  final String id;
  String name;
  String description;
  Color coverColor;
  IconData icon;
  List<String> songIds;

  Playlist({
    required this.id,
    required this.name,
    required this.description,
    required this.coverColor,
    required this.icon,
    required this.songIds,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'coverColor': coverColor.toARGB32(),
        'iconCode': icon.codePoint,
        'iconFontFamily': icon.fontFamily,
        'songIds': songIds,
      };

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
        id: json['id'],
        name: json['name'],
        description: json['description'] ?? '',
        coverColor: Color(json['coverColor'] ?? 0xFF43E6D5),
        icon: json['iconCode'] == Icons.favorite.codePoint 
            ? Icons.favorite 
            : json['iconCode'] == Icons.queue_music.codePoint 
                ? Icons.queue_music 
                : Icons.album,
        songIds: List<String>.from(json['songIds'] ?? []),
      );
}

class EqPreset {
  final String name;
  final List<double> gains;

  const EqPreset({required this.name, required this.gains});
}

class ThemePalette {
  final String id;
  final String name;
  final Color yellow;
  final Color pink;
  final Color cyan;
  final Color red;
  final Color purple;
  final Color dark;
  final Color bg;
  final Color cardBg;
  final Color text;

  const ThemePalette({
    required this.id,
    required this.name,
    required this.yellow,
    required this.pink,
    required this.cyan,
    required this.red,
    required this.purple,
    required this.dark,
    required this.bg,
    required this.cardBg,
    required this.text,
  });
}
