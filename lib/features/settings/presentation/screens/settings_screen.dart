import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../main.dart';
import '../../../../services/battery_service.dart';
import '../../../../shared/widgets/custom_audio_notification_bar.dart';
import '../../../about/presentation/screens/about_screen.dart';
import '../../../downloads/presentation/screens/youtube_download_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _currentLanguage = 'en';

  @override
  void initState() {
    super.initState();
    _loadCurrentLanguage();
  }

  Future<void> _loadCurrentLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString('app_language_code') ?? 'en';
    if (mounted) {
      setState(() => _currentLanguage = lang);
    }
  }

  Future<void> _setLanguage(String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language_code', langCode);
    setState(() => _currentLanguage = langCode);
    if (mounted) {
      AudioRepeaterApp.setLocale(context, Locale(langCode));
    }
  }

  Future<void> _openBatterySettings() async {
    if (await BatteryService.askToKeepRunning() || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).batteryOptimizationDesc),
        backgroundColor: AppColors.surfaceElevated,
      ),
    );
  }

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const CustomAudioNotificationBar(),
      appBar: AppBar(
        title: Text(l10n.settings),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          _buildSectionHeader(l10n.language),
          _buildCard(
            child: Column(
              children: [
                _buildLanguageOption('en', 'English', 'English'),
                const Divider(color: Colors.white12, height: 1),
                _buildLanguageOption('ar', 'العربية', 'Arabic'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader(l10n.batteryOptimization),
          _buildCard(
            padding: const EdgeInsets.all(16),
            child: _buildBatteryInfo(l10n),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('Downloads'),
          _buildCard(
            child: _buildLink(
              icon: Icons.cloud_download_rounded,
              title: l10n.youtubeDownload,
              subtitle: l10n.downloadPlaylist,
              onTap: () => _open(const YoutubeDownloadScreen()),
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader(l10n.about),
          _buildCard(
            child: _buildLink(
              icon: Icons.info_outline,
              title: l10n.aboutTitle,
              onTap: () => _open(const AboutScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 14,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCard({EdgeInsets? padding, required Widget child}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  Widget _buildLanguageOption(String langCode, String name, String subtitle) {
    return RadioListTile<String>(
      title: Text(name, style: const TextStyle(color: Colors.white)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
      value: langCode,
      groupValue: _currentLanguage,
      activeColor: AppColors.primary,
      onChanged: (_) => _setLanguage(langCode),
    );
  }

  Widget _buildBatteryInfo(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.batteryOptimizationDesc,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: _openBatterySettings,
          icon: const Icon(Icons.battery_charging_full, size: 18),
          label: Text(l10n.openBatterySettings),
        ),
      ],
    );
  }

  Widget _buildLink({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }
}
