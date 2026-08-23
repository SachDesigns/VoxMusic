import 'package:flutter/material.dart';
import '../models/song_model.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';
import '../widgets/song_options_menu.dart';

class ArtistsScreen extends StatefulWidget {
  final MusicController controller;
  final VoidCallback onOpenNowPlaying;
  final String? initialArtist;

  const ArtistsScreen({
    super.key,
    required this.controller,
    required this.onOpenNowPlaying,
    this.initialArtist,
  });

  @override
  State<ArtistsScreen> createState() => ArtistsScreenState();
}

class ArtistsScreenState extends State<ArtistsScreen> {
  String? _selectedArtist;

  @override
  void initState() {
    super.initState();
    _selectedArtist = widget.initialArtist;
  }

  void selectArtist(String artistName) {
    setState(() => _selectedArtist = artistName);
  }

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
                    text: 'PERFORMERS & BANDS',
                    color: pal.cyan,
                    borderColor: pal.dark,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'ARTISTS',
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
                  '${sortedArtists.length} ARTISTS',
                  style: TextStyle(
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
              itemCount: sortedArtists.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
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
                              Icons.person,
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
                                artistName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: pal.text,
                                ),
                              ),
                              Text(
                                '${songs.length} ${songs.length == 1 ? 'Track' : 'Tracks'} • ${firstSong.genre}',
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
      index: _selectedArtist != null && artistMap.containsKey(_selectedArtist) ? 1 : 0,
      children: [
        listWidget,
        if (_selectedArtist != null && artistMap.containsKey(_selectedArtist))
          _buildArtistDetail(context, _selectedArtist!, artistMap[_selectedArtist!]!, pal)
        else
          const SizedBox.shrink(),
      ],
    );
  }

  Widget _buildArtistDetail(BuildContext context, String artistName, List<Song> songs, dynamic pal) {
    final Map<String, List<Song>> albumMap = {};
    for (var s in songs) {
      final albumName = s.album.trim().isEmpty ? 'Unknown Album' : s.album.trim();
      albumMap.putIfAbsent(albumName, () => []).add(s);
    }
    final sortedAlbums = albumMap.keys.toList()..sort();
    
    final List<Song> orderedSongs = [];
    for (var album in sortedAlbums) {
      albumMap[album]!.sort((a, b) {
        if (a.trackNumber != null && b.trackNumber != null && a.trackNumber! > 0 && b.trackNumber! > 0) {
          return a.trackNumber!.compareTo(b.trackNumber!);
        }
        return a.title.compareTo(b.title);
      });
      orderedSongs.addAll(albumMap[album]!);
    }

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
              if (orderedSongs.isNotEmpty) {
                widget.controller.playSong(orderedSongs.first, queue: orderedSongs, collectionTitle: artistName.toUpperCase());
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
                    'PLAY ALL (${orderedSongs.length})',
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

          ...sortedAlbums.map((albumName) {
            final albumSongs = albumMap[albumName]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      VoxBadge(
                        text: 'ALBUM',
                        color: pal.cyan,
                        borderColor: pal.dark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          albumName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: pal.text,
                          ),
                        ),
                      ),
                      VoxIconButton(
                        icon: Icons.play_arrow,
                        color: pal.yellow,
                        borderColor: pal.dark,
                        size: 38,
                        onTap: () {
                          if (albumSongs.isNotEmpty) {
                            widget.controller.playSong(albumSongs.first, queue: albumSongs, collectionTitle: albumName.toUpperCase());
                            widget.onOpenNowPlaying();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: albumSongs.length,
                    itemBuilder: (context, index) {
                      final song = albumSongs[index];
                      final isCurrent = widget.controller.playingCollectionTitle == artistName.toUpperCase() && widget.controller.currentSong.id == song.id;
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
                              widget.controller.playSong(song, queue: orderedSongs, collectionTitle: artistName.toUpperCase());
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
          }),
        ],
      ),
    );
  }
}



