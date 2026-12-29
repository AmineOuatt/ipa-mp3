# Audio Repeater (Spotify Loop Studio) - App Context

## Overview
This is a Flutter-based mobile application designed to help users (such as musicians, transcribers, or language learners) isolate, loop, and save specific segments of local audio files. The app provides a precise scrubbing interface, an interactive waveform, and a library system to remember previously imported tracks and their saved segments.

## Key Features
1. **Audio Import**: Users can import local audio files (`mp3`, `wav`, `m4a`, `aac`, `ogg`, `flac`) using the device's native file picker.
2. **Interactive Waveform**: Shows a waveform-style placeholder for the audio. The waveform highlights the current loop region and allows users to tap to seek.
3. **A/B Looping**: 
   - Precise control over loop start and end boundaries using a dual-thumb range slider, dedicated "Set Start / Set End" buttons, or +/- 5s shifting.
   - Auto-looping functionality built on top of `just_audio` by listening to position streams and seeking back to the start when the end margin is reached.
4. **Segment Bookmarking**: Users can name and save their currently selected loop range as a segment. 
5. **Audio Library Manager**: Saves metadata (file paths, names, and associated segments) into local storage device data using JSON within `shared_preferences`.
6. **Auto Split**: The Split button listens to a recitation and finds its ayahs, on the phone and without internet. It then makes a segment for each page, rub', nisf, hizb or juz, in Hafs or in Warsh. An online audio must be downloaded first: the button **Download now** does it, there and in the library, and the online audio becomes the downloaded one.
7. **Dedicated Segment Player**: Tapping on a saved segment opens a modern, "Spotify-style" player screen (`SegmentPlayerScreen`) focused solely on playing that specific loop, featuring play/pause, skip controls, and loop toggles. A switch replaces the cover with the **mushaf**, which opens at the first ayah of the segment and follows the recitation. The book next to the play buttons of the main screen opens the mushaf of the whole audio.

## Tech Stack & Dependencies
* **Framework**: Flutter / Dart
* **Audio Playback**: `just_audio` (handles core playback, position/duration streams, seeking)
* **File Management**: `file_picker` (for selecting local media files)
* **Persistence**: `shared_preferences` (for saving the library list, segments, and last-opened file)
* **Background Playback**: `audio_service` and `audio_session` (media notification, lock screen and headset controls), `home_widget` (Android home screen widget)
* **Online Audio**: `http` (the mp3quran.net API and direct downloads), `youtube_explode_dart` (YouTube videos and playlists)
* **Speech Recognition**: `sherpa_onnx` with the model `Abdou/quran-asr-tiny` (MIT, trained on Hafs and Warsh)
* **Audio Conversion**: `ffmpeg_kit_flutter_new_min` (LGPL 3.0)
* **Theming**: `google_fonts` (the Plus Jakarta Sans font), and the Uthmanic Hafs and Qaloon fonts of the King Fahd Complex for the mushaf in Hafs and in Warsh. Their files must not be changed

## Architecture & Core Models
The code is split by feature. Screens hold the state, and small widgets draw it.

```
lib/
  main.dart     Starts the services and the app
  core/         Colors, theme, translations and small helpers
  models/       SavedAudioEntry, LoopBookmark, AudioGroup, DownloadTask
  services/     Audio handler, library, downloads, YouTube, notifications, home widget
  shared/       Widgets used by several features
  features/     player, library, quran, downloads, auto_split, settings, about
assets/
  fonts/        The fonts of the mushaf
  models/       The speech model
  quran/        The text of the Quran, with pages and rub', in Hafs and Warsh
```

### Data Models
* **`LoopBookmark`**: Represents a single saved loop. Stores a unique string `id`, `name`, `start` (Duration), and `end` (Duration). The `id` of an automatic segment holds its kind: `auto-page-<time>-<number>`.
* **`SavedAudioEntry`**: Represents an imported track. Stores the absolute `path`, a display `name`, and a list of `segments` (`LoopBookmark`s).
* **`AudioAyahs`**: The ayahs of an audio with their times, saved when it is split.
* **`AudioGroup`**: A folder of the library.
* **`DownloadTask`**: One download of the queue, with its status and progress.

### Services
* **`AppAudioHandler`**: Connects the player to the media notification, the lock screen and the home widget.
* **`AudioLibrary`**: Loads, saves and changes the audios and their groups.
* **`DownloadService`**: Runs the download queue, two at a time, and notes the state of each folder in its `.playlist.json`. `AudioLibrary.addDownloaded` then turns the online audio into the downloaded one.
* **`YoutubeService`**: Finds videos, playlists and the streams that can be downloaded, and downloads them in parts. `YoutubeLink` reads the link, and `YoutubePlaylist` the answers about a playlist. YouTube changes often: `flutter test test/youtube_live_test.dart --dart-define=live=true` tells whether it still works, and the list `_apps` is the first place to look if not.
* **`RecitationAnalyser`**: Finds the ayahs of an audio. It converts it (`AudioConverter`), cuts it at the pauses (`Loudness`), writes what is said (`RecitationModel`) and looks for it in the Quran (`AyahMatcher`). `auto_segments.dart` then makes the segments. The tests and their results are in `auto-split/RESULTS.md`.
* **`Mushaf`**: The pages of the Quran in one reading. `MushafView` shows them, and only builds the pages near the screen. `RecitedMushaf` makes it follow the player, for a segment and for the whole audio.

### Main UI Components
1. **`AudioLooperScreen` (Main Entry)**:
   - **Header**: Shows current track info, an `Import` button, and a hamburger menu to open the Audio Library panel.
   - **`LoopEditor` & Player Controls**: Displays the custom waveform, Range Slider, Timestamps, and primary playback manipulation buttons (Play/Pause, Loop toggle, segment shifting).
   - **List Section**: A scrollable list of `LoopBookmark` objects bound to the current track.
2. **`SegmentPlayerScreen`**: 
   - A dedicated "Now Playing" page styled dynamically from design files (e.g., `test.pen`).
   - Plays the isolated segment with a clean visual hierarchy, including an Album Art placeholder, track progress, and loop playback rules.
3. **`AudioMushafScreen`**:
   - The mushaf of the whole audio, with the play buttons of the main screen.
4. **`WaveformPainter`**:
   - A custom painter that reads double values (0.0 to 1.0) and draws vertical bars, highlighting the bars that fall inside the loop.
5. **`QuranBrowserMode` and `SurahSelectionScreen`**:
   - The reciters of mp3quran.net and their suwar, which can be heard, used online or downloaded.
6. **`YoutubeDownloadScreen`**:
   - Finds a video or playlist from its link, or from the text that the Share button of YouTube gives, and shows the download queue.

## Data Flow
- **Audio Loading**: `_openAudio` loads an audio into the player and adds it to the library. The waveform is a placeholder: `_drawWaveform` makes 96 random values, because the player cannot read the sound of a file.
- **Progress Tracking**: `_onPosition` follows the live playtime. When the position exceeds `_loopEnd` while looping is enabled, the app natively triggers a `seek` back to `_loopStart` to prevent playback stoppage. While the segment player is open, it repeats its own segment instead.
- **Storage**: Any changes to names, saved loops, or newly imported files are saved at once by `AudioLibrary`, as JSON in `SharedPreferences`.

## UI/UX Design & User Experience

The application deeply mirrors the design language of popular music streaming apps (specifically Spotify), emphasizing a dark, moody environment with vibrant, high-contrast accent colors and touch-friendly controls.

### 1. Visual Language & Theming
- **Color Palette**: 
  - **Backgrounds**: Deep blacks and dark greys (`#121212`, `#0C0D10`, `#181818`), creating a cinematic feel and saving battery on OLED screens.
  - **Accent**: "Spotify Green" (`#1DB954` and `#1ED760`), used for active states, play buttons, the active loop timeframe, and progress bars.
  - **Text**: Bright whites (`#FFFFFF`, `#F7F7F7`) for primary text and muted greys (`#A8ADB5`, `#9FA4AB`) for secondary information (timestamps, subtitles).
- **Typography**: Uses the `Plus Jakarta Sans` font consistently for a clean, modern, and highly legible geometric sans-serif aesthetic.

### 2. Main Screen Flow (`AudioLooperScreen`)
The main screen is divided into two distinct zones to facilitate heavy interaction while ensuring navigation remains clear:
- **Upper Workspace (Scrollable Area)**:
  - **Sticky Header**: Shows track context alongside a distinct `Import` button and library toggle.
  - **Segments Window**: The line above the segments is pulled up, and they fill the screen, with a search bar and the filter.
  - **Segment List**: A sleek, scrollable list acting as the focal point. Each segment card features inline "Delete" and "Modify"(rename) actions so users do not have to dive into deep menus to manage their workspaces.
- **Lower Control Deck (Fixed Bottom Bar)**:
  - **Visual Waveform**: Built into a rounded, gradient-backed card, it draws direct visual focus. The active loop boundary is heavily highlighted in green over the dark grey waveform, making the "A/B constraint" instantly readable.
  - **Precision Scrubbing**: Directly beneath the waveform is a dual-thumb range slider, allowing physical manipulation of the loop barriers seamlessly.
  - **Button Deck**: Organized spatially. Micro-adjustments (`-5s Segment`, `+5s Segment`) sit above core boundary markers (`Set Start`, `Set End`), which flank a massive, unmissable Play/Pause button.

### 3. Segment Playing Experience (`SegmentPlayerScreen`)
When a user taps a saved segment, they are launched into an immersive "Now Playing" page styled from a dedicated `.pen` file mockup. 
- **Focus**: The UI strips away the complex timeline editors and focuses solely on the isolated loop.
- **Components**:
  - **Album Art Placeholder**: A large, central gradient block reserving space for future cover art.
  - **Focused Progress Bar**: Instead of showing the entire track's timeline, the progress bar zeroes in *only* on the segment's length. The timer displays time elapsed *within* the loop, rather than the absolute track time.
  - **Media Controls**: A dedicated control strip with a heavily emphasized Play button, accompanied by 'Skip Back', 'Skip Forward', and a 'Loop' toggle to break or enforce the loop rule.

### 4. Interactive Details & Micro-Interactions
- **Haptic Feedback**: The app utilizes `HapticFeedback.selectionClick()` and `HapticFeedback.mediumImpact()` liberally to give physical weight to slider snaps, boundary-setting, and loop toggles. 
- **Seamless Recovery**: If an audio track completes naturally, the listener stream catches the `completed` state and instantly bounces the user back to the loop's start edge to provide unbroken playback.
- **Swipes**: Every page follows the finger (`SwipeTransitionsBuilder` in the theme). A page opened with `fullscreenDialog: true` comes from below and is left with a swipe down. The others come from the side and are left with a swipe from left to right. On the main screen, this swipe brings the Audio Library (`SidePanel`). In Arabic the sides are the other way round.
- **Modals**: Naming tracks/segments opens a high-contrast dark alert dialog, and accessing the library slides up a stylized Bottom Sheet covering 72% of the screen, mimicking modern iOS/Android native sheet behaviors.
