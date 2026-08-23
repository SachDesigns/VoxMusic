import 'package:flutter/material.dart';
import '../models/song_model.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';
import '../widgets/song_options_menu.dart';

class GenresScreen extends StatefulWidget {
  final MusicController controller;
  final VoidCallback onOpenNowPlaying;

  const GenresScreen({
    super.key,
    required this.controller,
    required this.onOpenNowPlaying,
  });

  @override
  State<GenresScreen> createState() => GenresScreenState();
}

class GenresScreenState extends State<GenresScreen> {
  String? _selectedGenre;

  bool handleBack() {
    if (_selectedGenre != null) {
      setState(() => _selectedGenre = null);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;
    final allSongs = widget.controller.allSongs;

    final Map<String, List<Song>> genreMap = {};
    for (final s in allSongs) {
      final g = s.genre.trim().isEmpty ? 'General Audio' : s.genre.trim();
      genreMap.putIfAbsent(g, () => []).add(s);
    }
    final sortedGenres = genreMap.keys.toList()..sort();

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
                    text: 'MUSIC STYLES & GENRES',
                    color: pal.cyan,
                    borderColor: pal.dark,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'GENRES',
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
                  '${sortedGenres.length} GENRES',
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

          if (sortedGenres.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Text(
                  'NO GENRES FOUND',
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
              itemCount: sortedGenres.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final genreName = sortedGenres[index];
                final songs = genreMap[genreName]!;
                final colors = [pal.purple, pal.cyan, pal.yellow, pal.pink];
                final color = colors[index % colors.length];

                return GestureDetector(
                  onTap: () => setState(() => _selectedGenre = genreName),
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
                              Icons.category,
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
                                genreName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: pal.text,
                                ),
                              ),
                              Text(
                                '${songs.length} ${songs.length == 1 ? 'Track' : 'Tracks'}',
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
      index: _selectedGenre != null && genreMap.containsKey(_selectedGenre) ? 1 : 0,
      children: [
        listWidget,
        if (_selectedGenre != null && genreMap.containsKey(_selectedGenre))
          _buildGenreDetail(context, _selectedGenre!, genreMap[_selectedGenre!]!, pal)
        else
          const SizedBox.shrink(),
      ],
    );
  }

  Widget _buildGenreDetail(BuildContext context, String genreName, List<Song> songs, dynamic pal) {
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
                onTap: () => setState(() => _selectedGenre = null),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VoxBadge(
                      text: 'GENRE TRACKLIST',
                      color: pal.purple,
                      textColor: Colors.white,
                      borderColor: pal.dark,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      genreName,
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
                widget.controller.playSong(songs.first, queue: songs);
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
                    'PLAY ALL GENRE (${songs.length})',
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
              final isCurrent = widget.controller.playingCollectionTitle == genreName.toUpperCase() && widget.controller.currentSong.id == song.id;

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
                      widget.controller.playSong(song, queue: songs, collectionTitle: genreName.toUpperCase());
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



