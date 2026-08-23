import 'package:flutter/material.dart';
import '../models/song_model.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';
import '../widgets/song_options_menu.dart';

class AlbumsScreen extends StatefulWidget {
  final MusicController controller;
  final VoidCallback onOpenNowPlaying;
  final String? initialAlbum;

  const AlbumsScreen({
    super.key,
    required this.controller,
    required this.onOpenNowPlaying,
    this.initialAlbum,
  });

  @override
  State<AlbumsScreen> createState() => AlbumsScreenState();
}

class AlbumsScreenState extends State<AlbumsScreen> {
  String? _selectedAlbum;

  @override
  void initState() {
    super.initState();
    _selectedAlbum = widget.initialAlbum;
  }

  void selectAlbum(String albumName) {
    setState(() => _selectedAlbum = albumName);
  }

  bool handleBack() {
    if (_selectedAlbum != null) {
      setState(() => _selectedAlbum = null);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;
    final allSongs = widget.controller.allSongs;

    final Map<String, List<Song>> albumMap = {};
    for (final s in allSongs) {
      final a = s.album.trim().isEmpty ? 'Single Track' : s.album.trim();
      albumMap.putIfAbsent(a, () => []).add(s);
    }
    final sortedAlbums = albumMap.keys.toList()..sort();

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
                    text: 'VINYL & CASSETTE RELEASES',
                    color: pal.pink,
                    textColor: Colors.white,
                    borderColor: pal.dark,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'ALBUMS',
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
                color: pal.yellow,
                borderColor: pal.dark,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                borderRadius: 12,
                child: Text(
                  '${sortedAlbums.length} ALBUMS',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: pal.dark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (sortedAlbums.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Text(
                  'NO ALBUMS FOUND',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: pal.text,
                  ),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.78,
              ),
              itemCount: sortedAlbums.length,
              itemBuilder: (context, index) {
                final albumName = sortedAlbums[index];
                final songs = albumMap[albumName]!;
                final firstSong = songs.first;

                return GestureDetector(
                  onTap: () => setState(() => _selectedAlbum = albumName),
                  child: VoxCard(
                    color: pal.cardBg,
                    borderColor: pal.dark,
                    padding: const EdgeInsets.all(10),
                    borderRadius: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return Center(
                                child: VoxSongCover(
                                  song: firstSong,
                                  size: constraints.maxHeight,
                                  borderRadius: 12,
                                  isPlaying: false,
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          albumName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: pal.text,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${songs.length} ${songs.length == 1 ? 'Track' : 'Tracks'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: pal.text.withValues(alpha: 0.7),
                          ),
                        ),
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
      index: _selectedAlbum != null && albumMap.containsKey(_selectedAlbum) ? 1 : 0,
      children: [
        listWidget,
        if (_selectedAlbum != null && albumMap.containsKey(_selectedAlbum))
          _buildAlbumDetail(context, _selectedAlbum!, albumMap[_selectedAlbum!]!, pal)
        else
          const SizedBox.shrink(),
      ],
    );
  }

  Widget _buildAlbumDetail(BuildContext context, String albumName, List<Song> songs, dynamic pal) {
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
                onTap: () => setState(() => _selectedAlbum = null),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VoxBadge(
                      text: 'ALBUM TRACKLIST',
                      color: pal.cyan,
                      borderColor: pal.dark,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      albumName,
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
                  collectionTitle: albumName.toUpperCase(),
                );
                widget.onOpenNowPlaying();
              }
            },
            child: VoxCard(
              color: pal.pink,
              borderColor: pal.dark,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              borderRadius: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.play_arrow, color: Colors.white, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    'PLAY ALL ALBUM (${songs.length})',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: Colors.white,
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
              final isCurrent = widget.controller.playingCollectionTitle == albumName.toUpperCase() && widget.controller.currentSong.id == song.id;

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
                        collectionTitle: albumName.toUpperCase(),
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



