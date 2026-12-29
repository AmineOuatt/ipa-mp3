import 'dart:async';
import 'dart:math';

import 'package:audio_session/audio_session.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/audio_constants.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/audio_path.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/utils/platform.dart';
import '../../../../models/models.dart';
import '../../../../services/audio_handler.dart';
import '../../../../services/audio_library.dart';
import '../../../../services/download_service.dart';
import '../../../../services/notification_service.dart';
import '../../../../services/recitation_analyser.dart';
import '../../../../shared/widgets/name_dialog.dart';
import '../../../../shared/widgets/pull_up_sheet.dart';
import '../../../../shared/widgets/side_panel.dart';
import '../../../auto_split/auto_split_controller.dart';
import '../../../auto_split/presentation/split_audio.dart';
import '../../../auto_split/presentation/widgets/analysis_card.dart';
import '../../../auto_split/presentation/widgets/split_button.dart';
import '../../../downloads/presentation/screens/youtube_download_screen.dart';
import '../../../downloads/presentation/widgets/download_message.dart';
import '../../../library/presentation/widgets/group_dialogs.dart';
import '../../../library/presentation/widgets/library_panel.dart';
import '../../../library/presentation/widgets/library_sheet.dart';
import '../../../quran/presentation/screens/quran_browser_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../widgets/loop_editor.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/mushaf_button.dart';
import '../widgets/playback_controls.dart';
import '../widgets/segment_filter.dart';
import '../widgets/segment_list.dart';
import 'audio_mushaf_screen.dart';
import 'segment_player_screen.dart';

/// The main screen: plays an audio, and repeats a part of it.
class AudioLooperScreen extends StatefulWidget {
  const AudioLooperScreen({super.key});

  @override
  State<AudioLooperScreen> createState() => _AudioLooperScreenState();
}

class _AudioLooperScreenState extends State<AudioLooperScreen> {
  static const _skip = Duration(seconds: 5);

  final AudioPlayer _player = appPlayer;
  final AudioLibrary _library = AudioLibrary();
  final AutoSplitController _autoSplit = AutoSplitController(appAnalyser);
  SavedAudioEntry? _currentEntry;

  late bool _isPlaying = _player.playing;
  late Duration _position = _player.position;
  late Duration _duration = _player.duration ?? Duration.zero;
  List<double> _waveform = [];

  bool _isLooping = true;
  Duration _loopStart = Duration.zero;
  Duration _loopEnd = Duration.zero;
  String? _selectedSegmentId;

  /// The segment player repeats its segment itself.
  bool _isSegmentPlayerOpen = false;
  SegmentFilter _filter = SegmentFilter.all;

  final GlobalKey<SidePanelState> _sidePanel = GlobalKey();

  /// It is made once, because this screen is built again each time that the
  /// position moves. The library tells it when it changes.
  late final Widget _sideLibrary = _buildLibrary(
    close: () => _sidePanel.currentState?.close(),
  );

  final List<StreamSubscription> _subscriptions = [];

  /// The audio handler shows its own notification. Without it, on Android,
  /// this screen shows one.
  bool get _showsNotification =>
      appAudioHandler == null &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  @override
  void dispose() {
    // The player itself lives as long as the app.
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _autoSplit.dispose();
    super.dispose();
  }

  // Start

  Future<void> _initApp() async {
    await _loadLibrary();

    DownloadService.instance.onAudioDownloaded = _onAudioDownloaded;
    DownloadService.instance.onGroupCreated = (group) {
      if (mounted) _updateLibrary(() => _library.addGroup(group));
    };
    if (_showsNotification) {
      NotificationService().setActionCallback(_handleNotificationAction);
    }

    await _initAudioSession();
    _listenToPlayer();
  }

  Future<void> _loadLibrary() async {
    await _library.load();
    if (!mounted) return;
    setState(() {
      // The player may still be playing from before this screen was opened.
      final playingId = appAudioHandler?.mediaItem.value?.id;
      if (_currentEntry != null || playingId == null) return;
      _currentEntry = _library.find(playingId);
      if (_currentEntry != null) _loopEnd = _player.duration ?? _duration;
    });
  }

  Future<void> _initAudioSession() async {
    if (!isPhone) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      _subscriptions.add(
        session.becomingNoisyEventStream.listen((_) => _player.pause()),
      );

      appAudioHandler?.onSkipToNext = _skipToNextAudio;
      appAudioHandler?.onSkipToPrevious = _skipToPreviousAudio;
      appAudioHandler?.onStopRequested = _showStopped;
    } catch (e) {
      debugPrint('Audio session init skipped: $e');
    }
  }

  void _listenToPlayer() {
    _subscriptions.addAll([
      _player.positionStream.listen(
        _onPosition,
        onError: (e) => debugPrint('Position stream error: $e'),
      ),
      _player.durationStream.listen(
        _onDuration,
        onError: (e) => debugPrint('Duration stream error: $e'),
      ),
      _player.playerStateStream.listen(
        _onPlayerState,
        onError: (e) => debugPrint('Player state stream error: $e'),
      ),
    ]);
  }

  // Following the player

  void _onPosition(Duration position) {
    if (!mounted) return;
    setState(() => _position = position);

    if (_isLooping &&
        !_isSegmentPlayerOpen &&
        _loopEnd > Duration.zero &&
        position >= _loopEnd) {
      _player.seek(_loopStart);
    }
    _showPlaybackNotification();
  }

  void _onDuration(Duration? duration) {
    if (!mounted) return;
    setState(() {
      _duration = duration ?? Duration.zero;
      if (_loopEnd == Duration.zero || _loopEnd > _duration) {
        _loopEnd = _duration;
      }
    });
  }

  void _onPlayerState(PlayerState state) {
    if (!mounted) return;
    setState(() => _isPlaying = state.playing);

    _showPlaybackNotification();
    if (_showsNotification && !state.playing) {
      NotificationService().cancelNotification();
    }

    if (state.processingState == ProcessingState.completed &&
        !_isSegmentPlayerOpen) {
      if (_isLooping) {
        _player.seek(_loopStart);
        _player.play();
      } else {
        _player.seek(Duration.zero);
        _player.pause();
      }
    }
  }

  void _showPlaybackNotification() {
    final entry = _currentEntry;
    if (!_showsNotification || !_isPlaying || entry == null) return;

    final position = formatDurationWithMs(_position);
    final duration = formatDurationWithMs(_duration);
    NotificationService().showPlaybackNotification(
      title: entry.name,
      subtitle: 'Playing â€¢ $position / $duration',
    );
  }

  void _handleNotificationAction(String action) {
    if (!mounted) return;

    switch (action) {
      case AudioConstants.actionPlayPause:
        _isPlaying ? _player.pause() : _player.play();
      case AudioConstants.actionPrevSegment:
        _seekBy(-_skip);
      case AudioConstants.actionNextSegment:
        _seekBy(_skip);
      case AudioConstants.actionStop:
        _player.stop();
        NotificationService().cancelNotification();
    }
  }

  // Playing

  Future<void> _togglePlaying() async {
    HapticFeedback.mediumImpact();
    if (_player.playing) {
      await _player.pause();
      return;
    }

    final entry = _currentEntry;
    final needsSource =
        _player.processingState == ProcessingState.idle ||
        _player.processingState == ProcessingState.completed;
    if (needsSource && entry != null) {
      try {
        await _player.setAudioSource(
          AudioSource.uri(audioUri(entry.path)),
          initialPosition: _position,
        );
        await _applyLoopMode();
      } catch (e) {
        debugPrint('Error recovering audio source: $e');
      }
    }
    await _player.play();
  }

  /// The handler is stopping the player, for example from the notification.
  void _showStopped() {
    if (!mounted) return;
    setState(() {
      _isPlaying = false;
      _position = Duration.zero;
    });
  }

  void _skipToNextAudio() => _skipAudio((index, count) => (index + 1) % count);

  void _skipToPreviousAudio() =>
      _skipAudio((index, count) => index <= 0 ? count - 1 : index - 1);

  /// Opens another audio of the queue. [target] receives the place of the
  /// open one, or -1, and how many there are.
  void _skipAudio(int Function(int index, int count) target) {
    final entry = _currentEntry;
    final queue = _library.queueOf(entry);
    if (queue.isEmpty) return;
    final index = entry == null ? -1 : queue.indexOf(entry);
    _openAudio(queue[target(index, queue.length)]);
  }

  void _seekBy(Duration offset) {
    final target = _position + offset;
    if (target < Duration.zero) {
      _player.seek(Duration.zero);
    } else {
      _player.seek(target > _duration ? _duration : target);
    }
  }

  void _skipBy(Duration offset) {
    HapticFeedback.selectionClick();
    _seekBy(offset);
  }

  /// Seeks from the progress slider, which stays inside the loop unless a
  /// saved segment is selected.
  void _seekInLoop(Duration position) {
    if (_isLooping && _selectedSegmentId == null) {
      if (position < _loopStart) {
        position = _loopStart;
      } else if (position > _loopEnd) {
        position = _loopEnd;
      }
    }
    _player.seek(position);
  }

  // Looping

  Future<void> _applyLoopMode() =>
      _player.setLoopMode(_isLooping ? LoopMode.one : LoopMode.off);

  void _toggleLooping() {
    HapticFeedback.selectionClick();
    setState(() => _isLooping = !_isLooping);
    _applyLoopMode();
  }

  void _changeLoop(Duration start, Duration end) {
    setState(() {
      _loopStart = start;
      _loopEnd = end;
    });
    if (_position < _loopStart || _position > _loopEnd) {
      _player.seek(_loopStart);
    }
  }

  void _startLoopHere() {
    HapticFeedback.mediumImpact();
    setState(() {
      _loopStart = _position;
      if (_loopStart > _loopEnd) _loopEnd = _duration;
      _selectedSegmentId = null;
    });
  }

  void _endLoopHere() {
    HapticFeedback.mediumImpact();
    setState(() {
      _loopEnd = _position;
      if (_loopEnd < _loopStart) _loopStart = Duration.zero;
      _selectedSegmentId = null;
    });
    _applyLoopMode();
  }

  void _resetLoop() {
    HapticFeedback.mediumImpact();
    setState(() {
      _loopStart = Duration.zero;
      _loopEnd = _duration;
      _selectedSegmentId = null;
    });
    _player.seek(Duration.zero);
    _applyLoopMode();
  }

  // Opening audios

  /// Plays [audio], and adds it to the library if it is not there.
  Future<void> _openAudio(SavedAudioEntry audio) async {
    try {
      if (audio.path.isEmpty) {
        if (mounted) _showMessage('Invalid audio path');
        return;
      }

      final isOpen =
          _currentEntry == audio &&
          _player.audioSource != null &&
          _player.processingState != ProcessingState.idle;
      if (isOpen) {
        if (!_player.playing) await _player.play();
        return;
      }

      await _player.setAudioSource(AudioSource.uri(audioUri(audio.path)));
      await _applyLoopMode();

      final saved = _library.find(audio.path);
      if (saved == null) {
        _library.audios.add(audio);
      } else {
        saved.updateSource(audio);
      }
      setState(() {
        _currentEntry = saved ?? audio;
        _loopStart = Duration.zero;
        _loopEnd = _player.duration ?? _duration;
        _selectedSegmentId = null;
        _filter = SegmentFilter.all;
      });

      await publishNowPlayingMetadata(
        id: audio.path,
        title: audio.name,
        artist: audio.sourceReciterName ?? 'MP360',
        duration: _player.duration ?? _duration,
      );
      _library.save();
      _drawWaveform();

      // Delay play to ensure audio is ready
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) _player.play();
      });
    } catch (e) {
      debugPrint('Error loading file: $e');
      if (mounted) _showMessage('Could not load audio: $e');
    }
  }

  /// Downloads an audio that is played from the internet.
  Future<void> _downloadAudio(SavedAudioEntry audio) async {
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final service = DownloadService.instance;

    final task = await service.downloadOnlineAudio(audio);
    showDownloadMessage(
      messenger,
      l10n.downloadStarted(audio.name),
      navigator: navigator,
    );
    await service.whenFinished(task);
    if (task.isFailed) {
      showDownloadMessage(messenger, l10n.downloadFailed);
    } else if (task.isCompleted && identical(audio, _currentEntry)) {
      showDownloadMessage(messenger, l10n.downloadReady);
    }
  }

  void _onAudioDownloaded(SavedAudioEntry audio, String? url) {
    if (!mounted) return;
    final entry = _currentEntry;
    _updateLibrary(() {
      _library.addDownloaded(audio, url);
      // Two entries of the same audio have become one.
      if (entry != null) _currentEntry = _library.find(entry.path) ?? entry;
    });
    if (url != null && _currentEntry?.path == audio.path) _playFromFile(url);
  }

  /// The open audio, which was played from [url], goes on from its file.
  Future<void> _playFromFile(String url) async {
    final source = _player.audioSource;
    final isPlayingUrl =
        source is UriAudioSource &&
        source.uri.toString() == url &&
        _player.processingState != ProcessingState.idle;
    if (!isPlayingUrl) return;

    final entry = _currentEntry!;
    final (start, end) = (_loopStart, _loopEnd);
    try {
      await _player.setAudioSource(
        AudioSource.uri(audioUri(entry.path)),
        initialPosition: _player.position,
      );
      if (!mounted) return;
      // They were lost while the player had no audio.
      setState(() {
        _loopStart = start;
        _loopEnd = end;
      });
      await publishNowPlayingMetadata(
        id: entry.path,
        title: entry.name,
        artist: entry.sourceReciterName ?? 'MP360',
        duration: _player.duration ?? _duration,
      );
    } catch (e) {
      debugPrint('Error playing the downloaded file: $e');
    }
  }

  /// The player cannot read the sound of an audio, so the bars are random.
  void _drawWaveform() {
    final random = Random();
    setState(() {
      _waveform = List.generate(96, (_) => random.nextDouble() * 0.8 + 0.2);
    });
  }

  Future<void> _importAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'm4a', 'aac', 'ogg', 'flac'],
    );
    final file = result?.files.single;
    final path = file?.path;
    if (file != null && path != null) {
      _openAudio(SavedAudioEntry(path: path, name: file.name));
    }
  }

  /// Opens the Quran browser, and then the audio that is chosen there.
  Future<void> _openQuranBrowser([
    QuranBrowserMode browser = const QuranBrowserMode(),
  ]) async {
    final audio = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(builder: (_) => browser),
    );
    if (mounted && audio is SavedAudioEntry) _useQuranAudio(audio);
  }

  Future<void> _useQuranAudio(SavedAudioEntry audio) async {
    final online = _library.findOnlineVersion(audio);
    if (online != null) {
      final updated = SavedAudioEntry(
        path: audio.path,
        name: audio.name,
        segments: online.segments,
        groupId: online.groupId,
        ayahs: online.ayahs,
      );
      updated
        ..updateSource(online)
        ..updateSource(audio);
      _updateLibrary(() {
        _library.replace(online, updated);
        if (_currentEntry == online) _currentEntry = updated;
      });
      _openAudio(audio);
      return;
    }

    final saved = _library.find(audio.path);
    if (saved == null) {
      _updateLibrary(() => _library.audios.add(audio));
      _openAudio(audio);
    } else if (await confirmUseAgain(context, saved.name) && mounted) {
      _updateLibrary(() => saved.updateSource(audio));
      _openAudio(audio);
    }
  }

  /// Opens the Quran browser at the surah that [entry] comes from.
  void _openAudioSource(SavedAudioEntry entry) {
    String reciter = entry.sourceReciterName?.trim() ?? '';
    String surah = entry.sourceSurahName?.trim() ?? '';

    // Older entries only have them in their name: "Reciter - Surah".
    if (reciter.isEmpty && entry.name.contains(' - ')) {
      final [first, ...rest] = entry.name.split(' - ');
      reciter = first.trim();
      if (surah.isEmpty) surah = rest.join(' - ').trim();
    }

    if (reciter.isEmpty) {
      _showMessage('Source location is not available for this audio.');
      return;
    }
    _openQuranBrowser(
      QuranBrowserMode(
        initialReciterName: reciter,
        initialSurahName: surah,
        initialSurahId: entry.sourceSurahId,
      ),
    );
  }

  Future<void> _openScreen(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  /// Opens a page that comes from below, and that is left with a swipe down.
  Future<void> _openPlayer(Widget screen) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => screen, fullscreenDialog: true),
  );

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // Segments

  Future<void> _saveSegment() async {
    HapticFeedback.mediumImpact();
    final name = await showNameDialog(
      context,
      title: 'Save Loop Segment',
      hint: 'Enter segment name',
      action: 'SAVE',
      initialName: 'Segment ${_currentEntry!.segments.length + 1}',
    );
    if (name == null || !mounted) return;
    setState(() {
      _currentEntry?.segments.add(
        LoopBookmark(
          id: _newId(),
          name: name,
          start: _loopStart,
          end: _loopEnd,
        ),
      );
    });
    _saveCurrentEntry();
  }

  Future<void> _renameSegment(LoopBookmark segment) async {
    final name = await _askNewName('Edit Segment Name', segment.name);
    if (name == null) return;
    setState(() => segment.name = name);
    _saveCurrentEntry();
  }

  void _deleteSegment(LoopBookmark segment) {
    setState(() {
      _currentEntry?.segments.removeWhere((s) => s.id == segment.id);
      _leaveEmptyFilter();
    });
    _saveCurrentEntry();
  }

  void _moveSegment(int from, int to) {
    setState(() {
      final segments = _currentEntry!.segments;
      segments.insert(to, segments.removeAt(from));
    });
    _saveCurrentEntry();
  }

  void _selectSegment(LoopBookmark segment) {
    setState(() {
      _loopStart = segment.start;
      _loopEnd = segment.end;
      _selectedSegmentId = segment.id;
    });
  }

  Future<void> _openSegment(LoopBookmark segment) async {
    _player.seek(segment.start);
    _player.play();
    _selectSegment(segment);

    final entry = _currentEntry!;
    // Next and previous stay in the kind of segments that the list shows.
    final segments = _filter.of(entry.segments);
    var last = segment;
    _isSegmentPlayerOpen = true;
    await _openPlayer(
      SegmentPlayerScreen(
        player: _player,
        segments: segments,
        initialIndex: segments.indexOf(segment),
        trackName: entry.name,
        ayahs: entry.ayahs,
        onSegmentChanged: (segment) => last = segment,
        onSegmentsUpdated: _saveCurrentEntry,
      ),
    );
    _isSegmentPlayerOpen = false;
    // The one that was played last goes on, with its new start and end.
    if (mounted) _selectSegment(last);
  }

  /// Opens the mushaf of the whole audio, at the ayah that is recited now.
  void _openMushaf() {
    HapticFeedback.selectionClick();
    // The whole audio goes on, and not only the segment that was chosen last.
    if (_selectedSegmentId != null) {
      setState(() {
        _loopStart = Duration.zero;
        _loopEnd = _duration;
        _selectedSegmentId = null;
      });
    }
    _openPlayer(
      AudioMushafScreen(
        player: _player,
        openAudio: () => _currentEntry,
        onSeek: _seekInLoop,
        onPrevious: _skipToPreviousAudio,
        onBack: () => _skipBy(-_skip),
        onTogglePlaying: _togglePlaying,
        onForward: () => _skipBy(_skip),
        onNext: _skipToNextAudio,
      ),
    );
  }

  /// Goes back to all the segments when the last one of a kind is gone.
  void _leaveEmptyFilter() {
    if (_filter.of(_currentEntry?.segments ?? const []).isEmpty) {
      _filter = SegmentFilter.all;
    }
  }

  Future<void> _splitAudio() async {
    HapticFeedback.mediumImpact();
    final audio = _currentEntry!;
    final kinds = await splitAudio(
      context,
      audio: audio,
      library: _library,
      controller: _autoSplit,
      openAudio: () => _currentEntry,
      download: () => _downloadAudio(audio),
    );
    // The user may have opened another audio meanwhile.
    if (kinds == null || !mounted || _currentEntry != audio) return;
    setState(() => _filter = SegmentFilter.firstOf(kinds));
  }

  // Library

  void _updateLibrary(VoidCallback change) {
    setState(change);
    _library.save();
  }

  void _saveCurrentEntry() {
    final entry = _currentEntry;
    if (entry == null || !_library.audios.contains(entry)) return;
    _library.save();
  }

  String _newId() => DateTime.now().millisecondsSinceEpoch.toString();

  /// Asks for a name. Returns null if the user cancels or leaves it empty.
  Future<String?> _askNewName(
    String title,
    String currentName, {
    String hint = 'Enter new name',
    String action = 'SAVE',
  }) async {
    final name = await showNameDialog(
      context,
      title: title,
      hint: hint,
      action: action,
      initialName: currentName,
    );
    return name == null || name.isEmpty || !mounted ? null : name;
  }

  Future<void> _renameAudio(SavedAudioEntry audio) async {
    final name = await _askNewName('Edit Audio Name', audio.name);
    if (name == null) return;
    setState(() => audio.name = name);
    identical(audio, _currentEntry) ? _saveCurrentEntry() : _library.save();
  }

  void _moveAudio(SavedAudioEntry audio) {
    showGroupPicker(
      context,
      groups: _library.groups,
      onSelected: (groupId) => _updateLibrary(() => audio.groupId = groupId),
    );
  }

  void _deleteAudio(SavedAudioEntry audio) {
    if (_autoSplit.audio == audio) _autoSplit.cancel();
    // Its download, if it was started from the library.
    if (audio.isOnline) DownloadService.instance.removeTask(audio.path);
    _updateLibrary(() {
      _library.audios.remove(audio);
      if (_currentEntry == audio) {
        _currentEntry = null;
        _player.stop();
      }
    });
  }

  Future<void> _createGroup() async {
    final name = await _askNewName(
      'Create New Group',
      '',
      hint: 'Group name',
      action: 'CREATE',
    );
    if (name == null) return;
    _updateLibrary(
      () => _library.groups.add(AudioGroup(id: _newId(), name: name)),
    );
  }

  Future<void> _renameGroup(AudioGroup group) async {
    final name = await _askNewName(
      'Rename Group',
      group.name,
      hint: 'Group name',
      action: 'RENAME',
    );
    if (name != null) _updateLibrary(() => group.name = name);
  }

  void _addAudiosToGroup(AudioGroup group) {
    showAudioPicker(
      context,
      group: group,
      audios: _library.audios,
      onAdded: (selected) => _updateLibrary(() {
        for (final audio in selected) {
          audio.groupId = group.id;
        }
      }),
    );
  }

  void _openLibrary() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => LibrarySheet(
        builder: (controller) => _buildLibrary(
          close: () => Navigator.pop(context),
          scrollController: controller,
        ),
      ),
    );
  }

  Widget _buildLibrary({
    required VoidCallback close,
    ScrollController? scrollController,
  }) {
    return LibraryPanel(
      library: _library,
      scrollController: scrollController,
      onSelectAudio: (audio) {
        close();
        _openAudio(audio);
      },
      onDownloadAudio: _downloadAudio,
      onOpenAudioSource: _openAudioSource,
      onMoveAudio: _moveAudio,
      onRenameAudio: _renameAudio,
      onDeleteAudio: _deleteAudio,
      onCreateGroup: () {
        close();
        _createGroup();
      },
      onToggleGroup: (group) =>
          _updateLibrary(() => group.isExpanded = !group.isExpanded),
      onAddAudiosToGroup: _addAudiosToGroup,
      onRenameGroup: _renameGroup,
      onDeleteGroup: (group) =>
          _updateLibrary(() => _library.deleteGroup(group)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = _currentEntry;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SidePanel(
        key: _sidePanel,
        panel: _sideLibrary,
        page: SafeArea(
          top: false,
          bottom: false,
          child: PullUpSheet(
            page: _buildPlayer(entry),
            sheet: _buildSegments(entry),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayer(SavedAudioEntry? entry) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MainAppBar(
          audioName: entry?.name,
          onRename: () {
            if (entry != null) _renameAudio(entry);
          },
          onOpenLibrary: _openLibrary,
          onOpenYoutube: () => _openScreen(const YoutubeDownloadScreen()),
          onOpenQuran: _openQuranBrowser,
          onImport: _importAudio,
          onOpenSettings: () => _openScreen(const SettingsScreen()),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LoopEditor(
                waveform: _waveform,
                position: _position,
                duration: _duration,
                loopStart: _loopStart,
                loopEnd: _loopEnd,
                onSeek: _player.seek,
                onLoopChanged: _changeLoop,
              ),
              const SizedBox(height: 6),
              LoopButtons(
                isLooping: _isLooping,
                onToggleLooping: _toggleLooping,
                onSetStart: _startLoopHere,
                onReset: _resetLoop,
                onSetEnd: _endLoopHere,
                onSaveSegment: entry == null ? null : _saveSegment,
              ),
              const SizedBox(height: 8),
              PlayButtons(
                isPlaying: _isPlaying,
                onPrevious: _skipToPreviousAudio,
                onBack: () => _skipBy(-_skip),
                onTogglePlaying: _togglePlaying,
                onForward: () => _skipBy(_skip),
                onNext: _skipToNextAudio,
                lastButton: MushafButton(audio: entry, onOpen: _openMushaf),
              ),
              const SizedBox(height: 2),
              PlaybackProgress(
                position: _position,
                duration: _duration,
                onSeek: _seekInLoop,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSegments(SavedAudioEntry? entry) {
    return SegmentList(
      segments: entry?.segments ?? const [],
      ayahs: entry?.ayahs,
      selectedId: _selectedSegmentId,
      filter: _filter,
      onFilterChanged: (filter) => setState(() => _filter = filter),
      splitButton: entry == null
          ? null
          : ListenableBuilder(
              listenable: _autoSplit,
              builder: (context, _) => SplitButton(
                onPressed: _autoSplit.audio == null ? _splitAudio : null,
              ),
            ),
      card: AnalysisCard(controller: _autoSplit, openAudio: entry),
      onOpen: _openSegment,
      onRename: _renameSegment,
      onDelete: _deleteSegment,
      onMove: _moveSegment,
    );
  }
}
