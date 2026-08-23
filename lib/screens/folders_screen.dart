import 'package:flutter/material.dart';
import '../models/song_model.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';
import '../widgets/song_options_menu.dart';

class FoldersScreen extends StatefulWidget {
  final MusicController controller;
  final VoidCallback onOpenNowPlaying;

  const FoldersScreen({
    super.key,
    required this.controller,
    required this.onOpenNowPlaying,
  });

  @override
  State<FoldersScreen> createState() => FoldersScreenState();
}

class FoldersScreenState extends State<FoldersScreen> {
  String? _selectedFolder;

  bool handleBack() {
    if (_selectedFolder != null) {
      setState(() => _selectedFolder = null);
      return true;
    }
    return false;
  }

  String _extractFolderName(Song s) {
    if (s.localFilePath == null || s.localFilePath!.isEmpty) {
      return 'Music Library';
    }
    final path = s.localFilePath!.replaceAll('\\', '/');
    final parts = path.split('/').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return parts[parts.length - 2];
    }
    return 'Internal Music';
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;
    final allSongs = widget.controller.allSongs;

    final Map<String, List<Song>> folderMap = {};
    for (final s in allSongs) {
      final f = _extractFolderName(s);
      folderMap.putIfAbsent(f, () => []).add(s);
    }
    final sortedFolders = folderMap.keys.toList()..sort();

    Widget listWidget = SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 180),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  VoxBadge(
                    text: 'DEVICE DIRECTORIES',
                    color: pal.yellow,
                    borderColor: pal.dark,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'FOLDERS',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: pal.text,
                      letterSpacing: -0.5,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
              VoxCard(
                color: pal.pink,
                borderColor: pal.dark,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                borderRadius: 12,
                child: Text(
                  '${sortedFolders.length} FOLDERS',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (sortedFolders.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Text(
                  'NO AUDIO FOLDERS FOUND',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: pal.text,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sortedFolders.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final folderName = sortedFolders[index];
                final songs = folderMap[folderName]!;
                final colors = [pal.cyan, pal.yellow, pal.pink, pal.purple];
                final color = colors[index % colors.length];

                return GestureDetector(
                  onTap: () => setState(() => _selectedFolder = folderName),
                  child: VoxCard(
                    color: pal.cardBg,
                    borderColor: pal.dark,
                    padding: const EdgeInsets.all(12),
                    borderRadius: 14,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: pal.text, width: 2.0),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.folder_copy,
                              color: pal.text,
                              size: 24,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                folderName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: pal.text,
                                ),
                              ),
                              Text(
                                '${songs.length} ${songs.length == 1 ? 'Audio File' : 'Audio Files'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  color: pal.text.withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios, color: pal.text, size: 18),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );

    return IndexedStack(
      index: _selectedFolder != null && folderMap.containsKey(_selectedFolder) ? 1 : 0,
      children: [
        listWidget,
        if (_selectedFolder != null && folderMap.containsKey(_selectedFolder))
          _buildFolderDetail(context, _selectedFolder!, folderMap[_selectedFolder!]!, pal)
        else
          const SizedBox.shrink(),
      ],
    );
  }

  Widget _buildFolderDetail(BuildContext context, String folderName, List<Song> songs, dynamic pal) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 180),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VoxIconButton(
                icon: Icons.arrow_back,
                color: pal.yellow,
                borderColor: pal.dark,
                size: 42,
                onTap: () => setState(() => _selectedFolder = null),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VoxBadge(
                      text: 'LOCAL FOLDER CONTENTS',
                      color: pal.cyan,
                      borderColor: pal.dark,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      folderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: pal.text,
                        letterSpacing: -0.5,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          GestureDetector(
            onTap: () {
              if (songs.isNotEmpty) {
                widget.controller.playSong(
                  songs.first,
                  queue: songs,
                  collectionTitle: folderName.toUpperCase(),
                );
                widget.onOpenNowPlaying();
              }
            },
            child: VoxCard(
              color: pal.cyan,
              borderColor: pal.dark,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              borderRadius: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_arrow, color: pal.dark, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    'PLAY ALL FOLDER (${songs.length})',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: pal.dark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];
              final isCurrent = widget.controller.playingCollectionTitle == folderName.toUpperCase() && widget.controller.currentSong.id == song.id;

              final isSelected = widget.controller.selectedSongIds.contains(song.id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: VoxSongRow(
                  song: song,
                  pal: pal,
                  isCurrent: isCurrent,
                  isSelected: isSelected,
                  isSelectionMode: widget.controller.isSelectionMode,
                  onTap: () {
                    if (widget.controller.isSelectionMode) {
                      widget.controller.toggleSongSelection(song.id);
                    } else {
                      widget.controller.playSong(
                        song,
                        queue: songs,
                        collectionTitle: folderName.toUpperCase(),
                      );
                      widget.onOpenNowPlaying();
                    }
                  },
                  onLongPress: () {
                    widget.controller.toggleSongSelection(song.id);
                  },
                  onMoreTap: () {
                    showSongOptionsSheet(context, song: song, controller: widget.controller, pal: pal);
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}



