import 'package:flutter/material.dart';
import 'package:audiotags/audiotags.dart';
import '../models/song_model.dart';

void showTrackInfoSheet(BuildContext context, Song song, dynamic pal) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return FutureBuilder<Tag?>(
        future: song.isLocal && song.localFilePath != null 
            ? AudioTags.read(song.localFilePath!)
            : Future.value(null),
        builder: (context, snapshot) {
          final tag = snapshot.data;
          final displayYear = tag?.year?.toString() ?? song.year?.toString() ?? 'Unknown';
          
          return Container(
            padding: const EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: 24,
            ),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            decoration: BoxDecoration(
              color: pal.bg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(
                top: BorderSide(color: pal.text, width: 4),
                left: BorderSide(color: pal.text, width: 4),
                right: BorderSide(color: pal.text, width: 4),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TRACK INFORMATION',
                      style: TextStyle(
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
                      'COMPOSER',
                      song.composer?.isNotEmpty == true ? song.composer! : 'Unknown',
                      pal,
                    ),
                    _buildInfoRow(
                      'FORMAT',
                      song.fileExtension?.toUpperCase() ?? 'Unknown',
                      pal,
                    ),
                    _buildInfoRow(
                      'SIZE',
                      song.fileSize != null ? '${(song.fileSize! / (1024 * 1024)).toStringAsFixed(2)} MB' : 'Unknown',
                      pal,
                    ),
                    Builder(
                      builder: (context) {
                        String bitrateStr = 'Unknown';
                        if (song.fileSize != null && song.fileSize! > 0 && song.duration.inSeconds > 0) {
                          final kbps = (song.fileSize! * 8) / (song.duration.inSeconds * 1000);
                          bitrateStr = '~${kbps.round()} kbps';
                        }
                        return _buildInfoRow('BITRATE', bitrateStr, pal);
                      },
                    ),
                    _buildInfoRow(
                      'DURATION',
                      '${song.duration.inMinutes}:${(song.duration.inSeconds % 60).toString().padLeft(2, '0')}',
                      pal,
                    ),
                    _buildInfoRow('YEAR', displayYear, pal),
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
                    if (song.dateModified != null)
                      _buildInfoRow(
                        'MODIFIED',
                        DateTime.fromMillisecondsSinceEpoch(
                          song.dateModified! * 1000,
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
            ),
          );
        }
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
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              color: pal.text.withOpacity(0.6),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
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
