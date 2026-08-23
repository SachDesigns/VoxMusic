import 'package:flutter/material.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';
import '../widgets/song_options_menu.dart';
import '../models/song_model.dart';

class SongsScreen extends StatefulWidget {
  final MusicController controller;
  final VoidCallback onOpenNowPlaying;

  const SongsScreen({
    super.key,
    required this.controller,
    required this.onOpenNowPlaying,
  });

  @override
  State<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends State<SongsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isDraggingPill = false;
  String _currentDragLetter = '';
  double _dragPillY = 100.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScrollUpdate);
  }

  void _onScrollUpdate() {
    if (!_isDraggingPill && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScrollUpdate);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;
    final collectionSongs = widget.controller.allSongs;

    final int totalMs = collectionSongs.fold(0, (sum, s) => sum + s.duration.inMilliseconds);
    final int totalMinutes = totalMs ~/ 60000;
    final int totalHours = totalMinutes ~/ 60;
    final int remMins = totalMinutes % 60;
    final String durationText = totalHours > 0 ? '${totalHours}h ${remMins}m' : '${totalMinutes}m';
    
    final bool isPlayingFromThisList = widget.controller.playingCollectionTitle == 'ALL TRACKS' || widget.controller.playingCollectionTitle == null;
    final int playingIdx = isPlayingFromThisList ? collectionSongs.indexWhere((s) => s.id == widget.controller.currentSong.id) : -1;
    final String playingText = playingIdx >= 0 ? '#${playingIdx + 1}' : '-';

    return Stack(
      children: [
        CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VoxBadge(
                  text: 'SONGS: ${collectionSongs.length} • $durationText • PLAYING: $playingText',
                  color: pal.yellow,
                  borderColor: pal.dark,
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ALL TRACKS',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: pal.text,
                        letterSpacing: -0.5,
                        height: 1.1,
                      ),
                    ),
                    PopupMenuButton<SongSortType>(
                      color: pal.cardBg,
                      icon: Icon(Icons.sort, color: pal.text, size: 28),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: pal.dark, width: 2),
                      ),
                      onSelected: (SongSortType type) {
                        widget.controller.setSortType(type);
                      },
                      itemBuilder: (BuildContext context) => <PopupMenuEntry<SongSortType>>[
                        PopupMenuItem<SongSortType>(
                          value: SongSortType.titleAZ,
                          height: 36,
                          child: Text('Title (A-Z)', style: TextStyle(fontWeight: widget.controller.sortType == SongSortType.titleAZ ? FontWeight.w900 : FontWeight.w600, color: pal.text)),
                        ),
                        PopupMenuItem<SongSortType>(
                          value: SongSortType.titleZA,
                          height: 36,
                          child: Text('Title (Z-A)', style: TextStyle(fontWeight: widget.controller.sortType == SongSortType.titleZA ? FontWeight.w900 : FontWeight.w600, color: pal.text)),
                        ),
                        PopupMenuItem<SongSortType>(
                          value: SongSortType.dateAddedNewest,
                          height: 36,
                          child: Text('Newest First', style: TextStyle(fontWeight: widget.controller.sortType == SongSortType.dateAddedNewest ? FontWeight.w900 : FontWeight.w600, color: pal.text)),
                        ),
                        PopupMenuItem<SongSortType>(
                          value: SongSortType.dateAddedOldest,
                          height: 36,
                          child: Text('Oldest First', style: TextStyle(fontWeight: widget.controller.sortType == SongSortType.dateAddedOldest ? FontWeight.w900 : FontWeight.w600, color: pal.text)),
                        ),
                        PopupMenuItem<SongSortType>(
                          value: SongSortType.durationLongest,
                          height: 36,
                          child: Text('Duration (Longest)', style: TextStyle(fontWeight: widget.controller.sortType == SongSortType.durationLongest ? FontWeight.w900 : FontWeight.w600, color: pal.text)),
                        ),
                        PopupMenuItem<SongSortType>(
                          value: SongSortType.durationShortest,
                          height: 36,
                          child: Text('Duration (Shortest)', style: TextStyle(fontWeight: widget.controller.sortType == SongSortType.durationShortest ? FontWeight.w900 : FontWeight.w600, color: pal.text)),
                        ),
                        PopupMenuItem<SongSortType>(
                          value: SongSortType.artistAZ,
                          height: 36,
                          child: Text('Artist (A-Z)', style: TextStyle(fontWeight: widget.controller.sortType == SongSortType.artistAZ ? FontWeight.w900 : FontWeight.w600, color: pal.text)),
                        ),
                        PopupMenuItem<SongSortType>(
                          value: SongSortType.artistZA,
                          height: 36,
                          child: Text('Artist (Z-A)', style: TextStyle(fontWeight: widget.controller.sortType == SongSortType.artistZA ? FontWeight.w900 : FontWeight.w600, color: pal.text)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 11),
              ],
            ),
          ),
        ),

        if (collectionSongs.isEmpty)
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
                      'No tracks available!',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: pal.dark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 180),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                final song = collectionSongs[index];
                final isCurrent = isPlayingFromThisList && widget.controller.currentSong.id == song.id;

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
                          queue: collectionSongs,
                          collectionTitle: 'ALL TRACKS',
                        );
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
              childCount: collectionSongs.length,
            ),
          ),
        )
      ],
        ),

        Positioned(
          right: 2,
          top: 75,
          bottom: 145,
          child: _buildDraggablePill(pal, collectionSongs),
        ),

        if (_isDraggingPill && _currentDragLetter.isNotEmpty)
          Positioned(
            right: 28,
            top: _dragPillY.clamp(70.0, MediaQuery.of(context).size.height - 160.0),
            child: _buildFloatingLetterBadge(pal),
          ),
      ],
    );
  }

  Widget _buildDraggablePill(dynamic pal, List<Song> songs) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double totalHeight = constraints.maxHeight;
        final double pillHeight = 44.0;

        double progress = 0.0;
        if (_scrollController.hasClients &&
            _scrollController.position.maxScrollExtent > 0) {
          progress = (_scrollController.offset /
                  _scrollController.position.maxScrollExtent)
              .clamp(0.0, 1.0);
        }

        final double maxOffset = (totalHeight - pillHeight).clamp(0.0, double.infinity);
        final double topOffset =
            maxOffset > 0 ? (progress * maxOffset).clamp(0.0, maxOffset) : 0.0;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (details) =>
              _onPillSlide(details.localPosition.dy, totalHeight, pillHeight, songs),
          onVerticalDragUpdate: (details) =>
              _onPillSlide(details.localPosition.dy, totalHeight, pillHeight, songs),
          onVerticalDragEnd: (_) => setState(() => _isDraggingPill = false),
          onVerticalDragCancel: () => setState(() => _isDraggingPill = false),
          child: Container(
            width: 20,
            color: Colors.transparent,
            child: Stack(
              children: [
                Positioned(
                  top: topOffset,
                  right: 2,
                  child: Container(
                    width: 7,
                    height: pillHeight,
                    decoration: BoxDecoration(
                      color: _isDraggingPill ? pal.pink : pal.yellow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: pal.dark, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: pal.dark,
                          offset: const Offset(1, 1),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onPillSlide(double dy, double totalHeight, double pillHeight, List<Song> songs) {
    if (totalHeight <= pillHeight || !_scrollController.hasClients) return;
    final double fraction =
        (dy / (totalHeight - pillHeight)).clamp(0.0, 1.0);
    final double targetOffset =
        fraction * _scrollController.position.maxScrollExtent;

    String letter = '#';
    if (songs.isNotEmpty) {
      final int idx =
          (fraction * (songs.length - 1)).round().clamp(0, songs.length - 1);
      final String title = songs[idx].title.trim();
      if (title.isNotEmpty) {
        letter = title[0].toUpperCase();
      }
    }

    setState(() {
      _isDraggingPill = true;
      _currentDragLetter = letter;
      _dragPillY = dy.clamp(0.0, totalHeight - pillHeight) + 75.0;
    });
    _scrollController.jumpTo(targetOffset);
  }

  Widget _buildFloatingLetterBadge(dynamic pal) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: pal.yellow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.dark, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: pal.dark,
            offset: const Offset(3, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Center(
        child: Text(
          _currentDragLetter,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: pal.dark,
          ),
        ),
      ),
    );
  }
}



