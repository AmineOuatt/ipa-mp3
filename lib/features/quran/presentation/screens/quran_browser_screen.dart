import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';
import '../../../../services/download_service.dart';
import '../../../../services/quran_api.dart';
import '../../../../shared/widgets/custom_audio_notification_bar.dart';
import '../../../downloads/presentation/widgets/download_folder_dialog.dart';
import '../widgets/quran_search_box.dart';
import '../widgets/reciter_tile.dart';
import '../widgets/riwaya_filter.dart';
import 'surah_selection_screen.dart';

/// Lists the reciters. Returns the surah that the user chooses.
class QuranBrowserScreen extends StatefulWidget {
  const QuranBrowserScreen({super.key, this.source});

  /// The recitation to show first, if any.
  final AudioSourceInfo? source;

  @override
  State<QuranBrowserScreen> createState() => _QuranBrowserScreenState();
}

class _QuranBrowserScreenState extends State<QuranBrowserScreen> {
  static const _favoritesKey = 'favorite_reciters';
  static const _all = 'All';

  List<dynamic> _reciters = [];
  List<dynamic> _suwar = [];
  bool _isLoading = true;
  bool _hasFailed = false;

  List<String> _riwayat = [_all];
  String _riwaya = _all;
  String _query = '';
  List<String> _favorites = [];
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _hasFailed = false;
    });
    final prefs = await SharedPreferences.getInstance();
    _favorites = prefs.getStringList(_favoritesKey) ?? [];

    try {
      final quran = await fetchQuran();
      if (!mounted) return;
      final riwayat = {
        for (final reciter in quran.reciters) riwayaOf(reciter) ?? '',
      }..remove('');
      setState(() {
        _suwar = quran.suwar;
        _reciters = quran.reciters;
        _riwayat = [_all, ...riwayat.toList()..sort()];
        _isLoading = false;
      });
      _openSource();
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasFailed = true;
        });
      }
    }
  }

  void _openSource() {
    final source = widget.source;
    if (source == null) return;

    String nameOf(dynamic reciter) => '${reciter['name'] ?? ''}'.toLowerCase();
    final name = source.reciter.toLowerCase();
    final reciter =
        _reciters.where((r) => nameOf(r).trim() == name).firstOrNull ??
        _reciters.where((r) => nameOf(r).contains(name)).firstOrNull;
    if (reciter == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openReciter(reciter, source);
    });
  }

  Future<void> _toggleFavorite(String id) async {
    setState(() {
      if (!_favorites.remove(id)) _favorites.add(id);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, _favorites);
  }

  Future<void> _openReciter(dynamic reciter, [AudioSourceInfo? source]) async {
    final recordings = recordingsOf(reciter);
    if (recordings == null) return;

    final chosen = await Navigator.push<SavedAudioEntry>(
      context,
      MaterialPageRoute(
        builder: (context) => SurahSelectionScreen(
          reciterName: reciter['name'],
          recordings: recordings,
          suwar: recordedSuwar(recordings, _suwar),
          initialSurahName: source?.surah,
          initialSurahId: source?.surahId,
        ),
      ),
    );
    if (chosen != null && mounted) Navigator.pop(context, chosen);
  }

  void _downloadAll(dynamic reciter) {
    final recordings = recordingsOf(reciter);
    if (recordings == null) return;

    final name = '${reciter['name']}';
    final suwar = recordedSuwar(recordings, _suwar);
    downloadAsFolder(
      context,
      title: 'Download Full Folder of Suwar',
      text:
          'Download all ${suwar.length} suwar by $name into a dedicated folder '
          'in your library.',
      textColor: Colors.white70,
      label: 'Folder Name / Reciter',
      initialName: name,
      button: (submit) => TextButton(
        onPressed: submit,
        child: const Text(
          'DOWNLOAD ALL',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      start: (folder) => DownloadService.instance.enqueueQuranReciterDownload(
        reciterName: name,
        serverUrl: '${recordings['server']}',
        suwarToDownload: suwar,
        customFolderName: folder,
      ),
      message: (count, folder) => 'Queued $count suwar into folder "$folder"',
    );
  }

  bool _isShown(dynamic reciter) {
    final riwaya = riwayaOf(reciter)?.toLowerCase() ?? '';
    return '${reciter['name']}'.toLowerCase().contains(_query.toLowerCase()) &&
        (!_favoritesOnly || _favorites.contains('${reciter['id']}')) &&
        (_riwaya == _all || riwaya == _riwaya.toLowerCase());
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
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : (_hasFailed ? _buildFailure() : _buildReciters()),
    );
  }

  Widget _buildFailure() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Could not load the reciters.\nPlease check your internet connection.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _load,
            child: const Text(
              'TRY AGAIN',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReciters() {
    final reciters = _reciters.where(_isShown).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: QuranSearchBox(
                  hint: 'Search reciters...',
                  onChanged: (query) => setState(() => _query = query),
                ),
              ),
              const SizedBox(width: 12),
              _buildFavoritesButton(),
            ],
          ),
        ),
        if (_riwayat.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: RiwayaFilter(
              riwayat: _riwayat,
              selected: _riwaya,
              onChanged: (riwaya) => setState(() => _riwaya = riwaya),
            ),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: reciters.length,
            padding: const EdgeInsets.only(bottom: 20),
            itemBuilder: (context, index) {
              final reciter = reciters[index];
              final id = '${reciter['id']}';
              return ReciterTile(
                name: reciter['name'],
                isFavorite: _favorites.contains(id),
                onOpen: () => _openReciter(reciter),
                onDownload: () => _downloadAll(reciter),
                onToggleFavorite: () => _toggleFavorite(id),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFavoritesButton() {
    return Container(
      decoration: BoxDecoration(
        color: _favoritesOnly ? AppColors.primary : Colors.transparent,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(
          _favoritesOnly ? Icons.favorite : Icons.favorite_border,
          color: _favoritesOnly ? Colors.white : Colors.white70,
        ),
        onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
      ),
    );
  }
}
