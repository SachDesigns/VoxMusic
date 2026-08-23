import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';

class UpdateService {
  static const String _githubRepo = 'SachinXpert/VoxMusic';
  static const String _lastVersionKey = 'last_opened_version';
  static const String _ignoredUpdateKey = 'ignored_update_version';

  static Future<void> checkForUpdates(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      final lastOpenedVersion = prefs.getString(_lastVersionKey);
      if (lastOpenedVersion != null && _isVersionGreater(currentVersion, lastOpenedVersion)) {
        if (context.mounted) {
          _showWhatsNewDialog(context, currentVersion);
        }
      }
      
      await prefs.setString(_lastVersionKey, currentVersion);

      final response = await http.get(
        Uri.parse('https://api.github.com/repos/$_githubRepo/releases/latest'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final latestVersion = data['tag_name'].toString().replaceAll('v', '');
        final changelog = data['body'] ?? 'No changelog provided.';
        
        String? downloadUrl;
        if (data['assets'] != null && data['assets'].isNotEmpty) {
          downloadUrl = data['assets'][0]['browser_download_url'];
        }
        downloadUrl ??= data['html_url'];

        if (_isVersionGreater(latestVersion, currentVersion)) {
          final ignoredVersion = prefs.getString(_ignoredUpdateKey);
          if (ignoredVersion != latestVersion) {
            if (context.mounted) {
              _showUpdateAvailableDialog(context, latestVersion, changelog, downloadUrl, prefs);
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking for updates: $e');
    }
  }

  static bool _isVersionGreater(String v1, String v2) {
    final v1Parts = v1.split('+')[0].split('.');
    final v2Parts = v2.split('+')[0].split('.');
    
    for (int i = 0; i < 3; i++) {
      final p1 = i < v1Parts.length ? int.tryParse(v1Parts[i]) ?? 0 : 0;
      final p2 = i < v2Parts.length ? int.tryParse(v2Parts[i]) ?? 0 : 0;
      if (p1 > p2) return true;
      if (p1 < p2) return false;
    }
    return false;
  }

  static void _showWhatsNewDialog(BuildContext context, String version) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF00FFCC), width: 2), // Cyan border
        ),
        title: Row(
          children: [
            const Icon(Icons.celebration, color: Color(0xFF00FFCC)),
            const SizedBox(width: 10),
            Text(
              'App Updated!',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome to Vox Music v$version',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Enjoy the new features and improvements. Check the settings menu for our social links and more details.',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00FFCC),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text('AWESOME', style: GoogleFonts.outfit(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  static void _showUpdateAvailableDialog(
    BuildContext context, 
    String version, 
    String changelog, 
    String? downloadUrl,
    SharedPreferences prefs,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFFFD700), width: 2), // Yellow border
        ),
        title: Row(
          children: [
            const Icon(Icons.system_update, color: Color(0xFFFFD700)),
            const SizedBox(width: 10),
            Text(
              'Update Available',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Version v$version is out!',
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    changelog,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              prefs.setString(_ignoredUpdateKey, version);
              Navigator.pop(context);
            },
            child: const Text('LATER', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              if (downloadUrl != null) {
                final url = Uri.parse(downloadUrl);
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                }
              }
              if (context.mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.download, size: 18),
            label: Text('DOWNLOAD', style: GoogleFonts.outfit(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
