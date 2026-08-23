import 'package:flutter/material.dart';
import '../services/music_controller.dart';
import '../theme/Vox_theme.dart';
import '../widgets/Vox_widgets.dart';
import 'tab_customizer_screen.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsScreen extends StatefulWidget {
  final MusicController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _appVersion = info.version;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.controller.currentPalette;
    final textColor = pal.text;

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
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: pal.text,
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 20),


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
                style: TextStyle(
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
                if (ModalRoute.of(context)?.isCurrent == true) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) => TabCustomizerScreen(controller: widget.controller),
                    ),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 16),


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
                          style: TextStyle(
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
                        style: TextStyle(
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
                            style: TextStyle(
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
          const SizedBox(height: 16),


          VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            borderRadius: 18,
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Text(
                  'Theme Palette',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(VoxTheme.palettes.length, (index) {
                    final p = VoxTheme.palettes[index];
                    final isSelected = p.id == pal.id;
                    return GestureDetector(
                      onTap: () => widget.controller.setThemePalette(index),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [p.bg, p.yellow],
                            stops: const [0.5, 0.5],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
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
          ),
          const SizedBox(height: 16),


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
                      style: TextStyle(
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
                            style: TextStyle(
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
                const SizedBox(height: 24),
                Row(
                  children: [
                    Icon(Icons.folder_off, size: 18, color: textColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Excluded Folders',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: textColor,
                        ),
                      ),
                    ),
                    VoxIconButton(
                      icon: Icons.add,
                      color: pal.yellow,
                      borderColor: pal.dark,
                      onTap: () async {
                        final String? path = await FilePicker.platform.getDirectoryPath();
                        if (path != null) {
                          widget.controller.addExcludedFolder(path);
                        }
                      },
                    ),
                  ],
                ),
                if (widget.controller.excludedFolders.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ...widget.controller.excludedFolders.map((folder) {
                    final folderName = folder.split('/').where((s) => s.isNotEmpty).last;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: pal.yellow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: pal.dark, width: 2),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.folder_off, size: 16, color: pal.dark),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              folderName,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: pal.dark,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => widget.controller.removeExcludedFolder(folder),
                            child: Icon(Icons.close, color: pal.dark, size: 18),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),


          VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            borderRadius: 18,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.fullscreen, size: 20, color: textColor),
                    const SizedBox(width: 8),
                    Text(
                      'Immersive Mode',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
                Switch(
                  value: widget.controller.isImmersiveMode,
                  onChanged: (val) => widget.controller.setImmersiveMode(val),
                  activeThumbColor: pal.pink,
                  activeTrackColor: pal.pink.withValues(alpha: 0.3),
                  inactiveThumbColor: pal.dark,
                  inactiveTrackColor: pal.dark.withValues(alpha: 0.2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),


          VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            padding: const EdgeInsets.symmetric(vertical: 2),
            borderRadius: 18,
            child: SwitchListTile(
              activeThumbColor: pal.pink,
              activeTrackColor: pal.dark,
              inactiveThumbColor: pal.text.withValues(alpha: 0.5),
              inactiveTrackColor: pal.cardBg,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(
                'Haptic Feedback',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: textColor,
                ),
              ),
              subtitle: Text(
                'Subtle vibrations on taps',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                  color: textColor.withValues(alpha: 0.6),
                ),
              ),
              value: widget.controller.hapticsEnabled,
              onChanged: (val) {
                widget.controller.toggleHaptics();
                if (val) widget.controller.triggerHaptic();
              },
            ),
          ),
          
          const SizedBox(height: 30),
          VoxBadge(
            text: 'SUPPORT & FEEDBACK',
            color: pal.cyan,
            borderColor: pal.dark,
          ),
          const SizedBox(height: 16),

          VoxCard(
            color: pal.cardBg,
            borderColor: pal.dark,
            padding: const EdgeInsets.symmetric(vertical: 8),
            borderRadius: 18,
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: pal.pink,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: pal.dark, width: 2),
                    ),
                    child: const Icon(Icons.feedback, color: Colors.white, size: 20),
                  ),
                  title: Text(
                    'Send Feedback / Bug Report',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: textColor,
                    ),
                  ),
                  subtitle: Text(
                    'leafdesignsqueries@gmail.com',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      color: textColor.withValues(alpha: 0.6),
                    ),
                  ),
                  trailing: Icon(Icons.open_in_new, color: textColor, size: 16),
                  onTap: () async {
                    if (widget.controller.hapticsEnabled) widget.controller.triggerHaptic();
                    final Uri emailUri = Uri(
                      scheme: 'mailto',
                      path: 'leafdesignsqueries@gmail.com',
                      query: 'subject=Vox Music Feedback',
                    );
                    if (await canLaunchUrl(emailUri)) {
                      await launchUrl(emailUri);
                    }
                  },
                ),
                Divider(color: pal.dark.withValues(alpha: 0.1), height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: pal.yellow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: pal.dark, width: 2),
                    ),
                    child: Icon(Icons.local_cafe, color: pal.dark, size: 20),
                  ),
                  title: Text(
                    'Buy Me A Coffee',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      color: textColor,
                    ),
                  ),
                  subtitle: Text(
                    'To Support this project',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      color: textColor.withValues(alpha: 0.6),
                    ),
                  ),
                  trailing: Icon(Icons.open_in_new, color: textColor, size: 16),
                  onTap: () async {
                    if (widget.controller.hapticsEnabled) widget.controller.triggerHaptic();
                    final Uri url = Uri.parse('https://buymeacoffee.com/sachinxpert');
                    if (await canLaunchUrl(url)) {
                      await launchUrl(url, mode: LaunchMode.externalApplication);
                    }
                  },
                ),

                  const Divider(color: Colors.white10, height: 1),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.lightBlue,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: pal.dark, width: 2),
                      ),
                      child: Icon(Icons.alternate_email, color: pal.dark, size: 20),
                    ),
                    title: Text(
                      'Twitter',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: textColor,
                      ),
                    ),
                    subtitle: Text(
                      '@sachinxpert',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                        color: textColor.withValues(alpha: 0.6),
                      ),
                    ),
                    trailing: Icon(Icons.open_in_new, color: textColor, size: 16),
                    onTap: () async {
                      if (widget.controller.hapticsEnabled) widget.controller.triggerHaptic();
                      final Uri url = Uri.parse('https://twitter.com/sachinxpert');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url, mode: LaunchMode.externalApplication);
                      }
                    },
                  ),


                  const Divider(color: Colors.white10, height: 1),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blueAccent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: pal.dark, width: 2),
                      ),
                      child: Icon(Icons.send, color: pal.dark, size: 20),
                    ),
                    title: Text(
                      'Telegram',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: textColor,
                      ),
                    ),
                    subtitle: Text(
                      '@leafdesigns',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                        color: textColor.withValues(alpha: 0.6),
                      ),
                    ),
                    trailing: Icon(Icons.open_in_new, color: textColor, size: 16),
                    onTap: () async {
                      if (widget.controller.hapticsEnabled) widget.controller.triggerHaptic();
                      final Uri url = Uri.parse('https://t.me/leafdesigns');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url, mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
                  const Divider(color: Colors.white10, height: 1),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.tealAccent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: pal.dark, width: 2),
                      ),
                      child: Icon(Icons.language, color: pal.dark, size: 20),
                    ),
                    title: Text(
                      'Website',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: textColor,
                      ),
                    ),
                    subtitle: Text(
                      'leaf-designs.web.app',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                        color: textColor.withValues(alpha: 0.6),
                      ),
                    ),
                    trailing: Icon(Icons.open_in_new, color: textColor, size: 16),
                    onTap: () async {
                      if (widget.controller.hapticsEnabled) widget.controller.triggerHaptic();
                      final Uri url = Uri.parse('https://leaf-designs.web.app/');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url, mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
                ],
              ),
            ),

          const SizedBox(height: 32),
          Center(
            child: Text(
              'v${_appVersion.isNotEmpty ? _appVersion : "..."}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: textColor.withValues(alpha: 0.3),
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Made with ♥ by Sachin',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: textColor.withValues(alpha: 0.3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
