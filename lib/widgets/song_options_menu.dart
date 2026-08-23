import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../models/song_model.dart';
import '../services/music_controller.dart';
import 'Vox_widgets.dart';
import 'track_info_sheet.dart';

void showSongOptionsSheet(BuildContext context, {required Song song, required MusicController controller, required dynamic pal}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setState) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: pal.bg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        song.title,
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: pal.text),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        song.isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: song.isFavorite ? pal.pink : pal.text,
                      ),
                      onPressed: () {
                        controller.toggleFavorite(song);
                        setState(() {});
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
            _buildOptionItem(
              pal: pal,
              icon: Icons.playlist_add,
              label: 'Add to Playlist',
              onTap: () {
                Navigator.pop(ctx);
                showBulkAddToPlaylistSheet(context, songs: [song], controller: controller, pal: pal);
              },
            ),
            _buildOptionItem(
              pal: pal,
              icon: Icons.share,
              label: 'Share',
              onTap: () {
                Navigator.pop(ctx);
                if (song.localFilePath != null && song.localFilePath!.isNotEmpty) {
                  SharePlus.instance.share(
                    ShareParams(
                      files: [XFile(song.localFilePath!)],
                      text: 'Check out this song: ${song.title}',
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cannot share this file')));
                }
              },
            ),
            _buildOptionItem(
              pal: pal,
              icon: Icons.edit,
              label: 'Edit Tags',
              onTap: () {
                Navigator.pop(ctx);
                _showEditTagsDialog(context, song: song, controller: controller, pal: pal);
              },
            ),
            _buildOptionItem(
              pal: pal,
              icon: Icons.info_outline,
              label: 'Information',
              onTap: () {
                Navigator.pop(ctx);
                showTrackInfoSheet(context, song, pal);
              },
            ),
            _buildOptionItem(
              pal: pal,
              icon: Icons.ring_volume,
              label: 'Set as Ringtone',
              onTap: () async {
                Navigator.pop(ctx);
                final success = await controller.setRingtone(song);
                if (context.mounted) {
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ringtone set successfully!')));
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to set ringtone (Permission denied or error)')));
                  }
                }
              },
            ),
            _buildOptionItem(
              pal: pal,
              icon: Icons.delete,
              label: 'Delete',
              iconColor: pal.pink,
              textColor: pal.pink,
              onTap: () async {
                Navigator.pop(ctx);
                final success = await controller.deleteSong(song);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(success ? 'Song deleted successfully' : 'Failed to delete song (or cancelled)')),
                  );
                }
              },
            ),
          ],
        ),
        ),
      ),
      );
    },
  );
    },
  );
}

Widget _buildOptionItem({
  required dynamic pal,
  required IconData icon,
  required String label,
  required VoidCallback onTap,
  Color? iconColor,
  Color? textColor,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: VoxCard(
      color: pal.cardBg,
      borderColor: pal.dark,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: iconColor ?? pal.text),
          const SizedBox(width: 16),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: textColor ?? pal.text,
            ),
          ),
        ],
      ),
    ),
  );
}

void showBulkAddToPlaylistSheet(BuildContext context, {required List<Song> songs, required MusicController controller, required dynamic pal}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: pal.bg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                  'ADD TO PLAYLIST',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: pal.text),
                ),
                const SizedBox(height: 16),
                if (controller.playlists.isEmpty)
                  Text(
                    'No playlists available.',
                    style: TextStyle(color: pal.text, fontWeight: FontWeight.w600),
                  )
                else
                  ...controller.playlists.map((pl) {
                    bool allAdded = songs.every((s) => pl.songIds.contains(s.id));
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: VoxCard(
                        color: pal.cardBg,
                        borderColor: pal.dark,
                        padding: const EdgeInsets.all(12),
                        onTap: () {
                          if (!allAdded) {
                            for (final s in songs) {
                              controller.addSongToPlaylist(pl.id, s.id);
                            }
                            setState(() {}); // Update the bottom sheet state to show the check mark
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Added ${songs.length} song(s) to ${pl.name}')));
                            

                            Future.delayed(const Duration(milliseconds: 600), () {
                              if (context.mounted && Navigator.canPop(ctx)) {
                                Navigator.pop(ctx);
                              }
                            });
                          }
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(pl.name, style: TextStyle(fontWeight: FontWeight.w900, color: pal.text)),
                            Icon(
                              allAdded ? Icons.check_circle : Icons.add_circle,
                              color: allAdded ? pal.cyan : pal.pink,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
              ),
            ),
          );
        },
      );
    },
  );
}


void _showEditTagsDialog(BuildContext context, {required Song song, required MusicController controller, required dynamic pal}) {
  final titleCtrl = TextEditingController(text: song.title);
  final artistCtrl = TextEditingController(text: song.artist);
  final albumCtrl = TextEditingController(text: song.album);
  final albumArtistCtrl = TextEditingController(text: song.albumArtist ?? '');
  final genreCtrl = TextEditingController(text: song.genre);
  final yearCtrl = TextEditingController(text: song.year?.toString() ?? '');
  final trackCtrl = TextEditingController(text: song.trackNumber?.toString() ?? '');
  
  Uint8List? selectedImageBytes;

  showDialog(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: pal.bg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: pal.text, width: 4),
            ),
            title: Text('EDIT TAGS', style: TextStyle(fontWeight: FontWeight.w900, color: pal.text)),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (selectedImageBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          selectedImageBytes!,
                          height: 150,
                          width: 150,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 16),
                    VoxCard(
                      color: pal.pink,
                      borderColor: pal.dark,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      onTap: () async {
                        final result = await FilePicker.platform.pickFiles(type: FileType.image);
                        if (result != null && result.files.single.path != null) {
                          final bytes = await File(result.files.single.path!).readAsBytes();
                          setState(() {
                            selectedImageBytes = bytes;
                          });
                        }
                      },
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.image, color: Colors.white),
                          SizedBox(width: 8),
                          Text('CHANGE COVER ART', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildTagTextField(titleCtrl, 'Title', pal),
                    const SizedBox(height: 12),
                    _buildTagTextField(artistCtrl, 'Artist', pal),
                    const SizedBox(height: 12),
                    _buildTagTextField(albumCtrl, 'Album', pal),
                    const SizedBox(height: 12),
                    _buildTagTextField(albumArtistCtrl, 'Album Artist', pal),
                    const SizedBox(height: 12),
                    _buildTagTextField(genreCtrl, 'Genre', pal),
                    const SizedBox(height: 12),
                    _buildTagTextField(yearCtrl, 'Year', pal, isNumber: true),
                    const SizedBox(height: 12),
                    _buildTagTextField(trackCtrl, 'Track Number', pal, isNumber: true),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900, color: pal.text)),
              ),
              VoxCard(
                color: pal.yellow,
                borderColor: pal.dark,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                onTap: () async {
                  Navigator.pop(ctx);
                  final success = await controller.updateSongTags(
                    song,
                    titleCtrl.text.trim(),
                    artistCtrl.text.trim(),
                    albumCtrl.text.trim(),
                    albumArtistCtrl.text.trim().isEmpty ? null : albumArtistCtrl.text.trim(),
                    genreCtrl.text.trim().isEmpty ? null : genreCtrl.text.trim(),
                    int.tryParse(yearCtrl.text.trim()),
                    int.tryParse(trackCtrl.text.trim()),
                    selectedImageBytes,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(success ? 'Tags updated successfully' : 'Failed to update tags (or cancelled)')),
                    );
                  }
                },
                child: Text(
                  'SAVE',
                  style: TextStyle(fontWeight: FontWeight.w900, color: pal.dark),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

Widget _buildTagTextField(TextEditingController controller, String label, dynamic pal, {bool isNumber = false}) {
  return TextField(
    controller: controller,
    keyboardType: isNumber ? TextInputType.number : TextInputType.text,
    style: TextStyle(fontWeight: FontWeight.w600, color: pal.text),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: pal.text.withValues(alpha: 0.6)),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: pal.text, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: pal.pink, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}


