import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/music_controller.dart';
import '../theme/Vox_theme.dart';
import '../widgets/Vox_widgets.dart';
import 'tab_customizer_screen.dart';

class SettingsScreen extends StatefulWidget {
  final MusicController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;
    final textColor = pal.id == 'cyberpunk' ? Colors.white : pal.dark;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 180),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VoxBadge(
            text: 'SYSTEM PREFERENCES',
            color: pal.yellow,
            borderColor: pal.dark,
          ),
          const SizedBox(height: 14),
          Text(
            'SETTINGS',
            style: GoogleFonts.epilogue(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: pal.text,
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 20),

          // 1. Navigation Tabs
          VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            padding: const EdgeInsets.symmetric(vertical: 8),
            borderRadius: 18,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: pal.cyan,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pal.dark, width: 2),
                ),
                child: Icon(Icons.view_sidebar, color: pal.dark, size: 20),
              ),
              title: Text(
                'Customize Navigation Tabs',
                style: GoogleFonts.epilogue(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: textColor,
                ),
              ),
              subtitle: Text(
                'Reorder & hide tabs',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                  color: textColor.withValues(alpha: 0.6),
                ),
              ),
              trailing: Icon(Icons.arrow_forward_ios, color: textColor, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => TabCustomizerScreen(controller: widget.controller),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // 2. Theme Selection
          VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            borderRadius: 18,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Theme Palette',
                  style: GoogleFonts.epilogue(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: textColor,
                  ),
                ),
                Row(
                  children: List.generate(VoxTheme.palettes.length, (index) {
                    final p = VoxTheme.palettes[index];
                    final isSelected = p.id == pal.id;
                    return GestureDetector(
                      onTap: () => widget.controller.setThemePalette(index),
                      child: Container(
                        margin: const EdgeInsets.only(left: 8),
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: p.yellow,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? pal.dark : Colors.black26,
                            width: isSelected ? 3 : 1.5,
                          ),
                        ),
                        child: isSelected 
                          ? Icon(Icons.check, size: 16, color: pal.text) 
                          : null,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Audio Filter
          VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            borderRadius: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.filter_alt, size: 18, color: textColor),
                    const SizedBox(width: 8),
                    Text(
                      'Hide Short Audios',
                      style: GoogleFonts.epilogue(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [0, 30, 60, 90].map((seconds) {
                      final isSelected = widget.controller.minAudioDurationSeconds == seconds;
                      return GestureDetector(
                        onTap: () => widget.controller.setMinAudioDuration(seconds),
                        child: Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? pal.pink : pal.cardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: pal.text, width: 2),
                          ),
                          child: Text(
                            seconds == 0 ? 'Show All' : '${seconds}s',
                            style: GoogleFonts.epilogue(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: isSelected ? Colors.white : textColor,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. Sleep Timer
          VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            borderRadius: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.bedtime, size: 18, color: textColor),
                        const SizedBox(width: 8),
                        Text(
                          'Sleep Timer',
                          style: GoogleFonts.epilogue(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                    if (widget.controller.isSleepTimerActive)
                      Text(
                        '${widget.controller.sleepMinutesRemaining}m left',
                        style: GoogleFonts.epilogue(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: pal.pink,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [0, 15, 30, 45, 60, 90, 120].map((minutes) {
                      final isOff = minutes == 0;
                      final isActiveSelection = isOff ? !widget.controller.isSleepTimerActive : false; 
                      return GestureDetector(
                        onTap: () {
                           if (isOff) {
                             widget.controller.cancelSleepTimer();
                           } else {
                             widget.controller.startSleepTimer(minutes);
                           }
                           setState(() {});
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isActiveSelection ? pal.pink : pal.cardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: pal.text, width: 2),
                          ),
                          child: Text(
                            isOff ? 'Off' : '${minutes}m',
                            style: GoogleFonts.epilogue(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: isActiveSelection ? Colors.white : textColor,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          
        ],
      ),
    );
  }
}
