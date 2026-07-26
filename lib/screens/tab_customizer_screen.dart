import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/music_controller.dart';
import '../widgets/Vox_widgets.dart';

class TabCustomizerScreen extends StatefulWidget {
  final MusicController controller;

  const TabCustomizerScreen({super.key, required this.controller});

  @override
  State<TabCustomizerScreen> createState() => _TabCustomizerScreenState();
}

class _TabCustomizerScreenState extends State<TabCustomizerScreen> {
  static const List<Map<String, dynamic>> allAvailableTabs = [
    {'id': 'songs', 'label': 'Songs', 'icon': Icons.music_note},
    {'id': 'library', 'label': 'Songs', 'icon': Icons.library_music},
    {'id': 'albums', 'label': 'Albums', 'icon': Icons.album},
    {'id': 'artists', 'label': 'Artists', 'icon': Icons.people},
    {'id': 'folders', 'label': 'Folders', 'icon': Icons.folder},
    {'id': 'genres', 'label': 'Genres', 'icon': Icons.category},
    {'id': 'settings', 'label': 'Settings', 'icon': Icons.settings},
  ];

  late List<String> _orderedTabs;

  @override
  void initState() {
    super.initState();
    _syncOrderedTabs();
  }

  void _syncOrderedTabs() {
    final active = widget.controller.activeTabs;
    _orderedTabs = [];
    for (final id in active) {
      if (id == 'themes') {
        if (!_orderedTabs.contains('settings')) _orderedTabs.add('settings');
      } else if (!_orderedTabs.contains(id)) {
        _orderedTabs.add(id);
      }
    }
    // Ensure settings is in active
    if (!_orderedTabs.contains('settings')) {
      _orderedTabs.add('settings');
    }
    // Move settings to the end of active tabs (before SEP)
    _orderedTabs.remove('settings');
    
    // Trim if active is more than 4 (since settings will be 5th)
    while (_orderedTabs.length > 4) {
      _orderedTabs.removeLast();
    }
    _orderedTabs.add('settings');
    _orderedTabs.add('SEPARATOR_LINE');

    // Add remaining tabs to inactive
    for (final t in allAvailableTabs) {
      final id = t['id'] as String;
      if (!_orderedTabs.contains(id) && id != 'themes' && id != 'settings') {
        _orderedTabs.add(id);
      }
    }
  }

  void _onReorder(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) newIndex -= 1;
    final moved = _orderedTabs.removeAt(oldIndex);
    _orderedTabs.insert(newIndex, moved);

    int sepIdx = _orderedTabs.indexOf('SEPARATOR_LINE');
    List<String> active = _orderedTabs.sublist(0, sepIdx);
    List<String> inactive = _orderedTabs.sublist(sepIdx + 1);

    active.remove('settings');
    inactive.remove('settings');
    active.add('settings');

    while (active.length > 5) {
      final overflow = active.removeAt(active.length - 2); 
      inactive.insert(0, overflow);
    }

    _orderedTabs = [...active, 'SEPARATOR_LINE', ...inactive];

    widget.controller.updateActiveTabs(active);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;

    return Scaffold(
      backgroundColor: pal.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  VoxIconButton(
                    icon: Icons.arrow_back,
                    color: pal.yellow,
                    borderColor: pal.dark,
                    size: 44,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VoxBadge(
                          text: 'BAR CONFIGURATION',
                          color: pal.cyan,
                          borderColor: pal.dark,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'CUSTOMIZE TABS',
                          style: GoogleFonts.epilogue(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: pal.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                child: VoxCard(
                  color: pal.cardBg,
                  borderColor: pal.dark,
                  padding: const EdgeInsets.all(16),
                  borderRadius: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DRAG TABS UP OR DOWN TO REORDER',
                        style: GoogleFonts.epilogue(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: pal.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Top tabs above the line appear in your navigation bar (Max 5). Drag any tab across the line to show or hide it. Hold drag icon to move.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: pal.text.withValues(alpha: 0.75),
                        ),
                      ),
                      const SizedBox(height: 16),

                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: _orderedTabs.length,
                        onReorder: _onReorder,
                        itemBuilder: (context, idx) {
                          final itemId = _orderedTabs[idx];

                          if (itemId == 'SEPARATOR_LINE') {
                            return Container(
                              key: const ValueKey('SEPARATOR_LINE'),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  Expanded(child: Divider(color: pal.text, thickness: 2.5)),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      'HIDDEN TABS BELOW',
                                      style: GoogleFonts.epilogue(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: pal.text,
                                      ),
                                    ),
                                  ),
                                  Expanded(child: Divider(color: pal.text, thickness: 2.5)),
                                ],
                              ),
                            );
                          }

                          final tabMeta = allAvailableTabs.firstWhere(
                            (t) => t['id'] == itemId,
                            orElse: () => {'id': itemId, 'label': itemId.toUpperCase(), 'icon': Icons.circle},
                          );
                          final isLocked = itemId == 'settings';
                          final isVisible = idx < _orderedTabs.indexOf('SEPARATOR_LINE');

                          final cardContent = Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: isLocked
                                  ? pal.yellow
                                  : (isVisible ? pal.cardBg : pal.bg),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: isLocked ? pal.dark : pal.text, width: isVisible ? 2.5 : 2),
                            ),
                            child: Row(
                              children: [
                                if (isLocked)
                                  Icon(
                                    Icons.lock,
                                    color: pal.dark,
                                    size: 24,
                                  )
                                else
                                  ReorderableDragStartListener(
                                    index: idx,
                                    child: Container(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: Icon(
                                        Icons.drag_indicator,
                                        color: pal.text.withValues(alpha: isVisible ? 1.0 : 0.6),
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 6),
                                Icon(
                                  tabMeta['icon'] as IconData,
                                  color: (isLocked ? pal.dark : pal.text).withValues(alpha: isVisible ? 1.0 : 0.65),
                                  size: 24,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tabMeta['label'] as String,
                                        style: GoogleFonts.epilogue(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                          color: (isLocked ? pal.dark : pal.text).withValues(alpha: isVisible ? 1.0 : 0.75),
                                        ),
                                      ),
                                      if (isLocked)
                                        Text(
                                          'LOCKED • ALWAYS VISIBLE',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: pal.dark.withValues(alpha: 0.7),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );

                          return KeyedSubtree(
                            key: ValueKey(itemId),
                            child: cardContent,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

