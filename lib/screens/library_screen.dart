import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/song_model.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';
import '../widgets/song_options_menu.dart';

class LibraryScreen extends StatefulWidget {
  final MusicController controller;
  final VoidCallback onOpenNowPlaying;

  const LibraryScreen({
    super.key,
    required this.controller,
    required this.onOpenNowPlaying,
  });

  @override
  State<LibraryScreen> createState() => LibraryScreenState();
}

class LibraryScreenState extends State<LibraryScreen> {
  Playlist? selectedPlaylist;
  String? activeSpecialCollection;

  bool handleBack() {
    if (selectedPlaylist != null) {
      setState(() => selectedPlaylist = null);
      return true;
    }
    if (activeSpecialCollection != null) {
      setState(() => activeSpecialCollection = null);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;

    if (selectedPlaylist != null) {
      return _buildPlaylistDetail(context, selectedPlaylist!, pal);
    }
    if (activeSpecialCollection != null) {
      return _buildSpecialCollectionDetail(context, activeSpecialCollection!, pal);
    }

    final playlists = widget.controller.playlists;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 180),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VoxBadge(
                text: 'USER CASSETTE LIBRARY',
                color: pal.yellow,
                borderColor: pal.dark,
              ),
              const SizedBox(height: 14),
              Text(
                'MY LIBRARY',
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
          const SizedBox(height: 20),

          _buildSpecialCollectionCard(
            title: 'FAVORITE TRACKS',
            icon: Icons.favorite,
            cardColor: pal.pink,
            iconColor: Colors.white,
            pal: pal,
            onTap: () => setState(() => activeSpecialCollection = 'FAVORITE TRACKS'),
          ),
          const SizedBox(height: 12),
          _buildSpecialCollectionCard(
            title: 'RECENTLY ADDED',
            icon: Icons.history,
            cardColor: pal.yellow,
            iconColor: pal.dark,
            pal: pal,
            onTap: () => setState(() => activeSpecialCollection = 'RECENTLY ADDED'),
          ),
          const SizedBox(height: 12),
          _buildSpecialCollectionCard(
            title: 'MOST PLAYED',
            icon: Icons.local_fire_department,
            cardColor: pal.cyan,
            iconColor: pal.dark,
            pal: pal,
            onTap: () => setState(() => activeSpecialCollection = 'MOST PLAYED'),
          ),
          const SizedBox(height: 28),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PLAYLISTS',
                style: GoogleFonts.epilogue(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: pal.text,
                ),
              ),
              VoxButton(
                text: 'CREATE',
                icon: Icons.add,
                color: pal.pink,
                textColor: Colors.white,
                borderColor: pal.dark,
                height: 38,
                onTap: () => _showCreatePlaylistDialog(context, pal),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (playlists.isEmpty)
            VoxCard(
              color: pal.cardBg,
              borderColor: pal.dark,
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No custom playlists yet! Tap + CREATE above to make your first mix.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.epilogue(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: pal.text,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: playlists.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, idx) {
                final pl = playlists[idx];
                return VoxCard(
                  color: pal.cardBg,
                  borderColor: pal.dark,
                  onTap: () => setState(() => selectedPlaylist = pl),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: pl.coverColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: pal.dark, width: 2.5),
                        ),
                        child: Icon(pl.icon, color: pal.dark, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pl.name,
                              style: GoogleFonts.epilogue(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: pal.text,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${pl.songIds.length} tracks • ${pl.description}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: pal.text.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          widget.controller.deletePlaylist(pl.id);
                          setState(() {});
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(6.0),
                          child: Icon(Icons.delete_outline, color: pal.text),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSpecialCollectionCard({
    required String title,
    required IconData icon,
    required Color cardColor,
    required Color iconColor,
    required dynamic pal,
    required VoidCallback onTap,
  }) {
    return VoxCard(
      color: cardColor,
      borderColor: pal.dark,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: pal.cardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: pal.text, width: 2),
            ),
            child: Icon(icon, color: pal.text, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.epilogue(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: title == 'FAVORITE TRACKS' ? Colors.white : pal.dark,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            size: 20,
            color: title == 'FAVORITE TRACKS' ? Colors.white : pal.dark,
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialCollectionDetail(BuildContext context, String title, dynamic pal) {
    final all = widget.controller.allSongs;
    List<Song> songs;
    IconData icon;
    Color coverColor;

    if (title == 'FAVORITE TRACKS') {
      songs = all.where((s) => s.isFavorite).toList();
      icon = Icons.favorite;
      coverColor = pal.pink;
    } else if (title == 'RECENTLY ADDED') {
      songs = List<Song>.from(all)..sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
      icon = Icons.history;
      coverColor = pal.yellow;
    } else {
      songs = List<Song>.from(all)..sort((a, b) => b.playCount.compareTo(a.playCount));
      icon = Icons.local_fire_department;
      coverColor = pal.cyan;
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VoxButton(
                  text: 'Back to Library',
                  icon: Icons.arrow_back,
                  color: Colors.white,
                  textColor: pal.dark,
                  borderColor: pal.dark,
                  onTap: () => setState(() => activeSpecialCollection = null),
                ),
                const SizedBox(height: 20),
                VoxCard(
                  color: coverColor,
                  borderColor: pal.dark,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: pal.cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: pal.text, width: 2.5),
                        ),
                        child: Icon(icon, size: 32, color: pal.text),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: GoogleFonts.epilogue(
                                fontWeight: FontWeight.w900,
                                fontSize: 26,
                                color: title == 'FAVORITE TRACKS' ? Colors.white : pal.dark,
                                letterSpacing: -0.5,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${songs.length} Tracks',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: title == 'FAVORITE TRACKS' ? Colors.white : pal.dark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (songs.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            widget.controller.playSong(
                              songs.first,
                              queue: songs,
                              collectionTitle: title,
                            );
                            widget.onOpenNowPlaying();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: pal.cardBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: pal.text, width: 2.5),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.play_arrow, color: pal.text, size: 20),
                                const SizedBox(width: 4),
                                Text(
                                  'PLAY ALL',
                                  style: GoogleFonts.epilogue(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                    color: pal.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (songs.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(
              child: VoxCard(
                color: pal.cardBg,
                borderColor: pal.dark,
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No tracks available in $title yet!',
                    style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, color: pal.text),
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 180),
            sliver: SliverList.builder(
              itemCount: songs.length,
              itemBuilder: (context, idx) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _buildSongRow(
                    songs[idx],
                    pal,
                    collectionTitle: title,
                    queue: songs,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildSongRow(Song song, dynamic pal, {String? collectionTitle, List<Song>? queue}) {
    final targetCollection = collectionTitle ?? 'ALL TRACKS';
    final isCurrent = widget.controller.playingCollectionTitle == targetCollection && widget.controller.currentSong.id == song.id;
    final isSelected = widget.controller.selectedSongIds.contains(song.id);
    
    Widget? trailing;
    if (collectionTitle == 'MOST PLAYED') {
      trailing = Padding(
        padding: const EdgeInsets.only(left: 8.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: pal.dark.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${song.playCount}',
            style: GoogleFonts.epilogue(
              fontWeight: FontWeight.w900,
              fontSize: 12,
              color: pal.text,
            ),
          ),
        ),
      );
    }

    return VoxSongRow(
      song: song,
      pal: pal,
      isCurrent: isCurrent,
      isSelected: isSelected,
      isSelectionMode: widget.controller.isSelectionMode,
      trailing: trailing,
      onTap: () {
        if (widget.controller.isSelectionMode) {
          widget.controller.toggleSongSelection(song.id);
        } else {
          widget.controller.playSong(song, queue: queue, collectionTitle: collectionTitle);
        }
      },
      onLongPress: () {
        widget.controller.toggleSongSelection(song.id);
      },
      onMoreTap: () {
        showSongOptionsSheet(context, song: song, controller: widget.controller, pal: pal);
      },
    );
  }

  Widget _buildPlaylistDetail(BuildContext context, Playlist playlist, dynamic pal) {
    final playlistSongs = widget.controller.allSongs
        .where((s) => playlist.songIds.contains(s.id))
        .toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VoxButton(
                  text: 'Back to Playlists',
                  icon: Icons.arrow_back,
                  color: Colors.white,
                  textColor: pal.dark,
                  borderColor: pal.dark,
                  onTap: () => setState(() => selectedPlaylist = null),
                ),
                const SizedBox(height: 20),
                VoxCard(
                  color: playlist.coverColor,
                  borderColor: pal.dark,
                  child: Row(
                    children: [
                      Icon(playlist.icon, size: 48, color: pal.dark),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              playlist.name,
                              style: GoogleFonts.epilogue(
                                fontWeight: FontWeight.w900,
                                fontSize: 26,
                                color: pal.dark,
                                letterSpacing: -0.5,
                                height: 1.1,
                              ),
                            ),
                            Text(
                              playlist.description,
                              style: TextStyle(fontWeight: FontWeight.w700, color: pal.dark),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (playlistSongs.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(
              child: VoxCard(
                color: pal.yellow,
                borderColor: pal.dark,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      'No songs in this playlist yet! Tap + on any song to add it.',
                      style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, color: pal.dark),
                    ),
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 180),
            sliver: SliverList.builder(
              itemCount: playlistSongs.length,
              itemBuilder: (context, idx) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _buildSongRow(
                    playlistSongs[idx],
                    pal,
                    collectionTitle: playlist.name.toUpperCase(),
                    queue: playlistSongs,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  void _showCreatePlaylistDialog(BuildContext context, dynamic pal) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: pal.bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: pal.text, width: 4),
          ),
          title: Text(
            'NEW Vox PLAYLIST',
            style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, color: pal.text),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: pal.text),
                decoration: InputDecoration(
                  labelText: 'Playlist Title',
                  labelStyle: TextStyle(color: pal.text.withValues(alpha: 0.6)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: pal.text)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: pal.text)),
                ),
              ),
              TextField(
                controller: descCtrl,
                style: TextStyle(color: pal.text),
                decoration: InputDecoration(
                  labelText: 'Description',
                  labelStyle: TextStyle(color: pal.text.withValues(alpha: 0.6)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: pal.text)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: pal.text)),
                ),
              ),
            ],
          ),
          actions: [
            VoxButton(
              text: 'CREATE',
              color: pal.yellow,
              textColor: pal.dark,
              borderColor: pal.dark,
              onTap: () {
                if (nameCtrl.text.isNotEmpty) {
                  widget.controller.createPlaylist(
                    nameCtrl.text,
                    descCtrl.text.isEmpty ? 'Custom mix' : descCtrl.text,
                    pal.cyan,
                    Icons.album,
                  );
                }
                Navigator.pop(ctx);
              },
            ),
          ],
        );
      },
    );
  }

}
