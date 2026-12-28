import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/reading.dart';
import '../../../../services/download_service.dart';
import '../../../../shared/widgets/custom_audio_notification_bar.dart';
import '../../../downloads/presentation/widgets/download_folder_dialog.dart';
import '../recorded_suwar.dart';
import '../widgets/quran_search_box.dart';
import '../widgets/reciter_tile.dart';
import '../widgets/riwaya_filter.dart';
import 'surah_selection_screen.dart';

/// The reciters of mp3quran.net. Closes with the audio that the user chooses.
class QuranBrowserMode extends StatefulWidget {
  /// The reciter and surah to open at once, if any.
  final String? initialReciterName;
  final String? initialSurahName;
  final String? initialSurahId;

  const QuranBrowserMode({
    super.key,
    this.initialReciterName,
    this.initialSurahName,
    this.initialSurahId,
  });

  @override
  State<QuranBrowserMode> createState() => _QuranBrowserModeState();
}

class _QuranBrowserModeState extends State<QuranBrowserMode> {
  static const _allRiwayat = 'All';

  List<dynamic> _reciters = [];
  List<dynamic> _suwar = [];
  bool _isLoading = true;

  // Riwaya filter (e.g., Hafs, Warsh, Qalun)
  List<String> _riwayat = [_allRiwayat];
  String _selectedRiwaya = _allRiwayat;

  String _searchQuery = '';
  List<String> _favoriteReciterIds = [];
  bool _showFavoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final prefs = await SharedPreferences.getInstance();
    _favoriteReciterIds = prefs.getStringList('favorite_reciters') ?? [];

    try {
      final suwarResponse = await _fetch('suwar');
      final recitersResponse = await _fetch('reciters');
      if (suwarResponse.statusCode != 200 ||
          recitersResponse.statusCode != 200) {
        return;
      }

      final reciters = jsonDecode(recitersResponse.body)['reciters'] as List;
      final riwayat = {
        for (final reciter in reciters) _riwayaOf(reciter),
      }.where((riwaya) => riwaya.trim().isNotEmpty).toList()..sort();
      setState(() {
        _suwar = jsonDecode(suwarResponse.body)['suwar'];
        _reciters = reciters;
        _riwayat = [_allRiwayat, ...riwayat];
        _isLoading = false;
      });
      _openInitialReciter();
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// In Arabic, so that the lists can be searched in Arabic.
  Future<http.Response> _fetch(String list) =>
      http.get(Uri.parse('https://mp3quran.net/api/v3/$list?language=ar'));

  /// The way of reading of [reciter], or an empty text if it is not known.
  String _riwayaOf(dynamic reciter) {
    if (reciter['rewaya'] != null) return reciter['rewaya'].toString();
    final moshaf = _firstMoshaf(reciter);
    return (moshaf?['name'] ?? '').toString().split(' - ').first.trim();
  }

  /// A reciter may have several recordings. The app uses the first one.
  dynamic _firstMoshaf(dynamic reciter) {
    final moshaf = reciter['moshaf'];
    return moshaf is List ? moshaf.firstOrNull : null;
  }

  void _openInitialReciter() {
    final name = widget.initialReciterName?.toLowerCase().trim() ?? '';
    if (name.isEmpty) return;

    String nameOf(dynamic reciter) =>
        (reciter['name'] ?? '').toString().toLowerCase().trim();
    final reciter =
        _reciters.where((r) => nameOf(r) == name).firstOrNull ??
        _reciters.where((r) => nameOf(r).contains(name)).firstOrNull;
    if (reciter == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _openReciter(
        reciter,
        surahName: widget.initialSurahName,
        surahId: widget.initialSurahId,
      );
    });
  }

  Future<void> _toggleFavorite(String id) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (!_favoriteReciterIds.remove(id)) _favoriteReciterIds.add(id);
    });
    await prefs.setStringList('favorite_reciters', _favoriteReciterIds);
  }

  Future<void> _openReciter(
    dynamic reciter, {
    String? surahName,
    String? surahId,
  }) async {
    final moshaf = _firstMoshaf(reciter);
    if (moshaf == null) return;

    final audio = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahSelectionScreen(
          reciterName: reciter['name'],
          moshaf: moshaf,
          suwarList: _suwar,
          initialSurahName: surahName,
          initialSurahId: surahId,
        ),
      ),
    );
    if (audio != null && mounted) Navigator.pop(context, audio);
  }

  void _downloadReciter(dynamic reciter) {
    final moshaf = _firstMoshaf(reciter);
    if (moshaf == null) return;

    final reciterName = reciter['name'].toString();
    final suwar = recordedSuwar(moshaf, _suwar);
    downloadAsFolder(
      context,
      title: 'Download Full Folder of Suwar',
      text:
          'Download all ${suwar.length} suwar by $reciterName into a dedicated folder in your library.',
      textColor: Colors.white70,
      label: 'Folder Name / Reciter',
      initialName: reciterName,
      confirmButton: (onPressed) => TextButton(
        onPressed: onPressed,
        child: const Text(
          'DOWNLOAD ALL',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      start: (folder) => DownloadService.instance.enqueueQuranReciterDownload(
        reciterName: reciterName,
        serverUrl: moshaf['server'].toString(),
        suwarToDownload: suwar,
        customFolderName: folder,
        reading: Reading.fromRiwaya('${moshaf['name']}'),
      ),
      message: (count, folder) => 'Queued $count suwar into folder "$folder"',
    );
  }

  bool _isShown(dynamic reciter) {
    final name = reciter['name'].toString().toLowerCase();
    if (!name.contains(_searchQuery.toLowerCase())) return false;
    if (_showFavoritesOnly &&
        !_favoriteReciterIds.contains(reciter['id'].toString())) {
      return false;
    }
    return _selectedRiwaya == _allRiwayat ||
        _riwayaOf(reciter).toLowerCase() == _selectedRiwaya.toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const CustomAudioNotificationBar(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Audio Library',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
          ),
        ),
      ),
      body: Container(
        color: AppColors.background,
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : Column(
                children: [
                  _buildSearch(),
                  if (_riwayat.length > 1)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: RiwayaFilter(
                        riwayat: _riwayat,
                        selected: _selectedRiwaya,
                        onChanged: (riwaya) =>
                            setState(() => _selectedRiwaya = riwaya),
                      ),
                    ),
                  Expanded(child: _buildReciters()),
                ],
              ),
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: QuranSearchBox(
              hint: 'Search reciters...',
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            decoration: BoxDecoration(
              color: _showFavoritesOnly
                  ? AppColors.primary
                  : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(
                _showFavoritesOnly ? Icons.favorite : Icons.favorite_border,
                color: _showFavoritesOnly ? Colors.white : Colors.white70,
              ),
              onPressed: () =>
                  setState(() => _showFavoritesOnly = !_showFavoritesOnly),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReciters() {
    final reciters = _reciters.where(_isShown).toList();
    return ListView.builder(
      itemCount: reciters.length,
      padding: const EdgeInsets.only(bottom: 20),
      itemBuilder: (context, index) {
        final reciter = reciters[index];
        final id = reciter['id'].toString();
        return ReciterTile(
          name: reciter['name'],
          isFavorite: _favoriteReciterIds.contains(id),
          onOpen: () => _openReciter(reciter),
          onDownload: () => _downloadReciter(reciter),
          onToggleFavorite: () => _toggleFavorite(id),
        );
      },
    );
  }
}
