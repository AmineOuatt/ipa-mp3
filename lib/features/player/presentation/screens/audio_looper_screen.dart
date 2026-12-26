import 'dart:async';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';
import '../../../../services/audio_handler.dart';
import '../../../../services/audio_library.dart';
import '../../../../services/download_service.dart';
import '../../../../services/loop_player.dart';
import '../../../../services/notification_service.dart';
import '../../../../shared/widgets/name_dialog.dart';
import '../../../downloads/presentation/screens/youtube_download_screen.dart';
import '../../../library/presentation/widgets/library_dialogs.dart';
import '../../../library/presentation/widgets/library_panel.dart';
import '../../../quran/presentation/screens/quran_browser_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../widgets/loop_editor.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/playback_controls.dart';
import '../widgets/segment_list.dart';
import 'segment_player_screen.dart';

/// The main screen: the open audio, its loop and its segments.
class AudioLooperScreen extends StatefulWidget {
  const AudioLooperScreen({super.key});

  @override
  State<AudioLooperScreen> createState() => _AudioLooperScreenState();
}

class _AudioLooperScreenState extends State<AudioLooperScreen> {
  final _library = AudioLibrary();
  final _player = LoopPlayer(appPlayer);

  SavedAudioEntry? _current;
  String? _selectedSegmentId;
  List<double> _waveform = [];

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await _library.load();
    if (!mounted) return;

    DownloadService.instance.onAudioDownloaded = (audio) {
      if (mounted) _library.addDownloaded(audio);
    };
    DownloadService.instance.onGroupCreated = (group) {
      if (mounted) _library.addDownloadedGroup(group);
    };

    final handler = appAudioHandler;
    if (handler == null) {
      NotificationService().followPlayer(_player, title: () => _current?.name);
      return;
    }
    handler.onSkipToNext = () => _skipAudio(1);
    handler.onSkipToPrevious = () => _skipAudio(-1);
    handler.onStopRequested = _showStopped;

    // The audio may still be playing from before the screen was opened.
    final playing = _library.find(handler.mediaItem.value?.id ?? '');
    if (playing != null) {
      _player.clearLoop();
      setState(() => _current = playing);
    }
  }

  @override
  void dispose() {
    _player.dispose();
    _library.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // Opening and playing

  Future<void> _importAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'm4a', 'aac', 'ogg', 'flac'],
    );
    final file = result?.files.single;
    final path = file?.path;
    if (file != null && path != null) {
      await _open(SavedAudioEntry(path: path, name: file.name));
    }
  }

  Future<void> _open(SavedAudioEntry audio) async {
    if (audio.path.isEmpty) {
      _showMessage('Invalid audio path');
      return;
    }
    try {
      if (audio.path == _current?.path && _player.isReady) {
        if (!_player.isPlaying) await _player.play();
        return;
      }

      await _player.open(audio.path);
      final saved = _library.add(audio);
      _player.clearLoop();
      if (!mounted) return;
      setState(() {
        _current = saved;
        _waveform = _randomWaveform();
      });
      _select(null);

      // Gives the player time to be ready.
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) _player.play();
      });
    } catch (e) {
      debugPrint('Error loading file: $e');
      _showMessage('Could not load audio: $e');
    }
  }

  /// The bars are only decoration: they do not come from the audio.
  List<double> _randomWaveform() {
    final random = Random();
    return List.generate(96, (_) => random.nextDouble() * 0.8 + 0.2);
  }

  void _skipAudio(int step) {
    final next = _library.neighbour(_current, step);
    if (next != null) _open(next);
  }

  void _showStopped() {
    HapticFeedback.mediumImpact();
    _player.stopAtStart();
  }

  // Quran

  Future<void> _browseQuran([AudioSourceInfo? source]) async {
    final chosen = await Navigator.push<SavedAudioEntry>(
      context,
      MaterialPageRoute(
        builder: (_) => QuranBrowserScreen(source: source),
        fullscreenDialog: true,
      ),
    );
    if (chosen != null && mounted) await _useSurah(chosen);
  }

  void _openSource(SavedAudioEntry audio) {
    final source = audio.source;
    if (source == null) {
      _showMessage('Source location is not available for this audio.');
      return;
    }
    _browseQuran(source);
  }

  Future<void> _useSurah(SavedAudioEntry surah) async {
    final online = _library.findOnline(surah);
    if (online != null) {
      final replacement = _library.replace(online, surah);
      if (_current?.path == online.path) {
        setState(() => _current = replacement);
      }
    } else {
      final existing = _library.find(surah.path);
      if (existing != null && !await confirmReuse(context, existing.name)) {
        return;
      }
      _library.add(surah);
    }
    await _open(surah);
  }

  // Library

  void _openLibrary() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => LibraryPanel(
        library: _library,
        onOpen: (audio) {
          Navigator.pop(context);
          _open(audio);
        },
        onOpenSource: _openSource,
        onDelete: _delete,
        onCreateGroup: () {
          Navigator.pop(context);
          _createGroup();
        },
      ),
    );
  }

  void _delete(SavedAudioEntry audio) {
    _library.remove(audio);
    if (audio == _current) {
      setState(() => _current = null);
      _player.stop();
    }
  }

  Future<void> _createGroup() async {
    final name = await showNameDialog(
      context,
      title: 'Create New Group',
      hint: 'Group name',
      action: 'CREATE',
    );
    if (name != null && name.isNotEmpty) _library.createGroup(name);
  }

  Future<void> _renameCurrent() async {
    final audio = _current;
    if (audio == null) return;
    final name = await showNameDialog(
      context,
      title: 'Edit Audio Name',
      hint: 'Enter new name',
      action: 'SAVE',
      initialName: audio.name,
    );
    if (name != null && name.isNotEmpty) {
      audio.name = name;
      _library.update(audio);
      _showInNotification();
    }
  }

  // Segments

  Future<void> _saveSegment(SavedAudioEntry audio) async {
    HapticFeedback.mediumImpact();
    final name = await showNameDialog(
      context,
      title: 'Save Loop Segment',
      hint: 'Enter segment name',
      action: 'SAVE',
      initialName: 'Segment ${audio.segments.length + 1}',
    );
    if (name == null) return;
    audio.segments.add(
      LoopBookmark(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        start: _player.loopStart,
        end: _player.loopEnd,
      ),
    );
    _library.update(audio);
  }

  Future<void> _renameSegment(
    SavedAudioEntry audio,
    LoopBookmark segment,
  ) async {
    final name = await showNameDialog(
      context,
      title: 'Edit Segment Name',
      hint: 'Enter new name',
      action: 'SAVE',
      initialName: segment.name,
    );
    if (name != null && name.isNotEmpty) {
      segment.name = name;
      _library.update(audio);
      _showInNotification();
    }
  }

  void _playSegment(SavedAudioEntry audio, LoopBookmark segment) {
    _player.seek(segment.start);
    _player.play();
    _player.setLoop(segment.start, segment.end);
    if (!_player.isLooping) _player.toggleLooping();
    _select(segment);
    _push(
      SegmentPlayerScreen(
        player: _player,
        audio: audio,
        initialIndex: audio.segments.indexOf(segment),
        onSegmentChanged: _select,
        onBoundsChanged: () => _library.update(audio),
      ),
    );
  }

  /// Marks the segment that is being repeated. Null when it is another part.
  void _select(LoopBookmark? segment) {
    setState(() => _selectedSegmentId = segment?.id);
    _showInNotification();
  }

  void _showInNotification() {
    final audio = _current;
    if (audio == null) return;
    final segment = audio.segments
        .where((segment) => segment.id == _selectedSegmentId)
        .firstOrNull;
    publishNowPlayingMetadata(
      id: audio.path,
      title: audio.name,
      artist: segment?.name ?? audio.sourceReciterName ?? 'MP360',
    );
  }

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _library,
      builder: (context, _) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: MainAppBar(
          audioName: _current?.name,
          onRename: _renameCurrent,
          onOpenLibrary: _openLibrary,
          onOpenYoutube: () => _push(const YoutubeDownloadScreen()),
          onOpenQuran: _browseQuran,
          onImport: _importAudio,
          onOpenSettings: () => _push(const SettingsScreen()),
        ),
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    final audio = _current;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: ListenableBuilder(
            listenable: _player,
            builder: (context, _) => Column(
              children: [
                LoopEditor(player: _player, waveform: _waveform),
                const SizedBox(height: 6),
                PlaybackControls(
                  player: _player,
                  stayInLoop: _selectedSegmentId == null,
                  onTogglePlaying: () => _player.togglePlaying(audio?.path),
                  onSkipAudio: _skipAudio,
                  onLoopEdited: () => _select(null),
                  onSaveSegment: audio == null
                      ? null
                      : () => _saveSegment(audio),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SegmentList(
            segments: audio?.segments ?? const [],
            selectedId: _selectedSegmentId,
            onOpen: (segment) => _playSegment(audio!, segment),
            onRename: (segment) => _renameSegment(audio!, segment),
            onDelete: (segment) {
              audio!.segments.removeWhere((s) => s.id == segment.id);
              _library.update(audio);
            },
            onMove: (from, to) {
              audio!.segments.insert(to, audio.segments.removeAt(from));
              _library.update(audio);
            },
          ),
        ),
      ],
    );
  }
}
