import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/song_model.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';
import '../widgets/song_options_menu.dart';

class ArtistsScreen extends StatefulWidget {
  final MusicController controller;
  final VoidCallback onOpenNowPlaying;

  const ArtistsScreen({
    super.key,
    required this.controller,
    required this.onOpenNowPlaying,
  });

  @override
  State<ArtistsScreen> createState() => ArtistsScreenState();
}

class ArtistsScreenState extends State<ArtistsScreen> {
  String? _selectedArtist;

  bool handleBack() {
    if (_selectedArtist != null) {
      setState(() => _selectedArtist = null);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;
    final allSongs = widget.controller.allSongs;

    final Map<String, List<Song>> artistMap = {};
    for (final s in allSongs) {
      final a = s.artist.trim().isEmpty ? 'Unknown Artist' : s.artist.trim();
      artistMap.putIfAbsent(a, () => []).add(s);
    }
    final sortedArtists = artistMap.keys.toList()..sort();

    if (_selectedArtist != null && artistMap.containsKey(_selectedArtist)) {
      return _buildArtistDetail(context, _selectedArtist!, artistMap[_selectedArtist!]!, pal);
    }

    return SingleChildScrollView(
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
                    text: 'PERFORMERS & BANDS',
                    color: pal.cyan,
                    borderColor: pal.dark,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'ARTISTS',
                    style: GoogleFonts.epilogue(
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
                  '${sortedArtists.length} ARTISTS',
                  style: GoogleFonts.epilogue(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: pal.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (sortedArtists.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Text(
                  'NO ARTISTS FOUND',
                  style: GoogleFonts.epilogue(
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
              itemCount: sortedArtists.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final artistName = sortedArtists[index];
                final songs = artistMap[artistName]!;
                final firstSong = songs.first;
                final colors = [pal.yellow, pal.cyan, pal.pink, pal.purple];
                final color = colors[index % colors.length];

                return GestureDetector(
                  onTap: () => setState(() => _selectedArtist = artistName),
                  child: VoxCard(
                    color: pal.cardBg,
                    borderColor: pal.dark,
                    padding: const EdgeInsets.all(14),
                    borderRadius: 14,
                    child: Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: pal.text, width: 2.5),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.person,
                              color: pal.text,
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                artistName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.epilogue(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: pal.text,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${songs.length} ${songs.length == 1 ? 'Track' : 'Tracks'} • ${firstSong.genre}',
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
  }

  Widget _buildArtistDetail(BuildContext context, String artistName, List<Song> songs, dynamic pal) {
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
                onTap: () => setState(() => _selectedArtist = null),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VoxBadge(
                      text: 'ARTIST CATALOG',
                      color: pal.pink,
                      textColor: Colors.white,
                      borderColor: pal.dark,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      artistName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.epilogue(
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
                    'PLAY ALL (${songs.length})',
                    style: GoogleFonts.epilogue(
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
              final isCurrent = widget.controller.playingCollectionTitle == artistName.toUpperCase() && widget.controller.currentSong.id == song.id;

              final isSelected = widget.controller.selectedSongIds.contains(song.id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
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
                      widget.controller.playSong(song, queue: songs, collectionTitle: artistName.toUpperCase());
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
