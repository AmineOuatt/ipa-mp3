# MP360

A Flutter app for Android and iPhone that repeats parts of an audio, mainly to
help memorise the Quran.

- Open an audio file from the phone, a surah from [mp3quran.net](https://mp3quran.net),
  or the sound of a YouTube video or playlist.
- Choose where the repetition starts and ends, and save that part as a named
  segment. Each segment has its own player.
- Keep the audios in a library, arranged in groups.
- Download surahs, whole reciters and playlists, to listen without internet.
- Control playback from the notification, the lock screen and, on Android, a home
  screen widget. It continues with the screen off.
- Use it in English or Arabic. Many screens are still only in English.

What remains to be done is in [PLAN.md](PLAN.md). How the code was cleaned, and
what must not be broken, is in [CLEANUP.md](CLEANUP.md).

## Run and check

```sh
flutter pub get
flutter run

dart format lib test
dart analyze
flutter test --no-pub
```

The analyzer only reports notices about deprecated Flutter names. The tests run
the whole app with a simulated player, so they need no phone and no internet. They
do not cover the notification, the widget or background playback, which need a real
phone.

To compare the look before and after a change, take a picture of every screen:

```sh
flutter test --no-pub --dart-define=SHOTS=<folder> test/screenshots_test.dart
```

## Release

**A push to `main` publishes a release.** GitHub builds the APK and the iPhone file
(`.github/workflows/dart.yml`) and replaces the files of release `v4.0`. A tag such
as `v4.6` makes a release with that name instead. The version of the app is in
`pubspec.yaml`.

## How it works

One `AudioPlayer` serves the whole app. It is created in `main.dart` and lives
until the app is closed, so the audio continues when a screen closes. `LoopPlayer`
decides what it repeats, for the main screen and the segment player alike.

Each layer uses only the ones below it:

1. **Screens** hold what is open or selected, and pass it to their widgets.
2. **Widgets** draw, and tell the screen what was pressed.
3. **Services** play, save, download and use the network. They know nothing about
   the screens.
4. **Models** are the data.

What is saved on the phone:

| Where | What |
|-------|------|
| `library`, `audioGroups` (shared preferences) | The audios with their segments, and the groups |
| `app_language_code`, `favorite_reciters` (shared preferences) | The language and the favourite reciters |
| `audios/<folder>/` (files) | The downloads. `.playlist.json` lists what belongs in the folder, and a file that ends in `.part` is not complete |

## Files

### `lib/`

| File | Contains |
|------|----------|
| `main.dart` | Starts the player, the notifications and the downloads, then the app and its language |

### `lib/core/`

| File | Contains |
|------|----------|
| `constants/app_colors.dart` | Every colour of the app |
| `theme/app_theme.dart` | The dark theme and the font |
| `l10n/app_en.arb`, `l10n/app_ar.arb` | The translations |
| `l10n/generated/` | Written by Flutter from the translations. Do not edit it |
| `utils/audio_path.dart` | Tells files from web addresses |
| `utils/duration_formatter.dart` | `01:05`, `01:05.3` |
| `utils/file_size_formatter.dart` | `1.5 MB` |

### `lib/models/`

| File | Contains |
|------|----------|
| `saved_audio_entry.dart` | An audio of the library, and where it comes from |
| `loop_bookmark.dart` | A segment |
| `audio_group.dart` | A group of the library |
| `download_task.dart` | A download, with its progress |
| `models.dart` | Imports all of them at once |

### `lib/services/`

| File | Contains |
|------|----------|
| `loop_player.dart` | The player: position, loop, jumps |
| `audio_library.dart` | The audios, segments and groups, and how they are saved |
| `audio_handler.dart` | The media controls of the notification and the lock screen |
| `notification_service.dart` | The notification of the downloads |
| `widget_service.dart` | What the Android widget shows |
| `quran_api.dart` | The reciters and surahs of mp3quran.net |
| `download_service.dart` | The queue of downloads |
| `download_folder.dart` | A folder of downloads and its `.playlist.json` |
| `running_download.dart` | A download in progress, which can be stopped |
| `file_download.dart` | Downloads a file, and continues one that was stopped |
| `youtube_service.dart` | Finds and downloads the sound of YouTube videos |

### `lib/features/`

| File | Contains |
|------|----------|
| **`player/`** | |
| `screens/audio_looper_screen.dart` | The main screen |
| `screens/segment_player_screen.dart` | The player of one segment |
| `widgets/main_app_bar.dart` | The top of the main screen |
| `widgets/loop_editor.dart` | The waveform and the limits of the loop |
| `widgets/waveform_painter.dart` | Draws the waveform. It is decoration, not the real sound |
| `widgets/playback_controls.dart` | The buttons of the main screen |
| `widgets/segment_list.dart`, `segment_tile.dart` | The saved segments |
| `widgets/segment_controls.dart` | The buttons of the segment player |
| `widgets/segment_progress.dart` | The position inside a segment |
| `widgets/segment_bounds_sheet.dart` | Changes where a segment starts and ends |
| **`library/`** | |
| `widgets/library_panel.dart` | The library, which opens over the main screen |
| `widgets/library_tiles.dart` | A row for an audio, and one for a group |
| `widgets/library_dialogs.dart` | Moving audios, and confirming |
| **`quran/`** | |
| `screens/quran_browser_screen.dart` | The reciters |
| `screens/surah_selection_screen.dart` | The surahs of a reciter |
| `widgets/reciter_tile.dart`, `surah_tile.dart` | Their rows |
| `widgets/riwaya_filter.dart` | Chooses a way of reading, such as Hafs or Warsh |
| `widgets/quran_search_box.dart` | The search box of both screens |
| **`downloads/`** | |
| `screens/youtube_download_screen.dart` | Finds a YouTube link, and shows the queue |
| `widgets/youtube_previews.dart` | The video or playlist that was found |
| `widgets/download_queue_sheet.dart` | The queue, over any screen |
| `widgets/download_task_tile.dart` | One download |
| `widgets/download_controls.dart` | Stop, resume or clear all |
| `widgets/download_folder_dialog.dart` | Asks for the folder of a group of downloads |
| `widgets/queued_message.dart` | The message with the "View queue" button |
| **`settings/`**, **`about/`** | |
| `screens/settings_screen.dart` | The language, and advice about battery saving |
| `screens/about_screen.dart` | The version of the app |

### `lib/shared/widgets/`

| File | Contains |
|------|----------|
| `custom_audio_notification_bar.dart` | The small player at the bottom of the other screens |
| `name_dialog.dart` | Asks for a name |
| `search_box.dart` | The search box of the library and the segments |

### `android/` and `ios/`

`MainActivity.kt` keeps the app running for background playback, and
`Mp3AppWidgetProvider.kt` is the home screen widget.
