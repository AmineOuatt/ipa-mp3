# Prompt: clean this project

You are cleaning MP360, a Flutter app for Android and iPhone that repeats parts
of an audio, mainly to help memorise the Quran.

**Goal:** the app does exactly what it did before, with fewer files, no unused
code, and each file doing one thing.

Read [README.md](README.md) for the architecture and [PLAN.md](PLAN.md) for the
planned features. Do not build planned features during the cleaning.

| Step | Status |
|------|--------|
| 1. Tests that describe what the app does today | Done |
| 2. Remove what nothing uses | Done |
| 3. Split the main screen | Done |
| 4. Split the download service | Done |
| 5. Split the other long screens | Done |
| 6. One place for the colours | Done |
| 7. Template leftovers | Done |
| 8. README | Done |

## Rules

1. Work only in this folder. Loop Studio (`mp3`) is another app: read it if
   needed, but do not change it.
2. Do one step at a time, in order. Run the checks after each step.
3. Do not change what the app does or how it looks, unless a step says so. If you
   find a bug, report it separately. Do not hide the fix inside a cleaning step.
4. Before deleting a file or function, search the whole project for uses,
   including `test/`, `android/`, `ios/`, `.github/` and `pubspec.yaml`. Say what
   you deleted and why it was unused.
5. Ask before deleting anything you did not create and cannot explain.
6. Keep every test. Change one only when a name or an import has moved, never to
   make a failure disappear.
7. Do not add a package, a layer or a pattern that no step asks for.
8. Commit or push only when the owner asks. A push to `main` starts a release
   build on GitHub.

## Checks

```sh
dart format lib test
dart analyze
flutter test --no-pub
```

- Before the cleaning: 1 test passes, and the analyzer reports 24 notices, all
  about Flutter names that are deprecated. Leave those notices alone, because
  replacing `package:flutter/material.dart` is a separate job.
- `dart` commands can run beside a `flutter` command. Never run two `flutter`
  commands at the same time in this folder.

## Where the code goes

| Folder | Contains | Must not contain |
|--------|----------|------------------|
| `lib/models/` | Data, and its conversion to and from JSON | Widgets, storage, network |
| `lib/services/` | Player, library, downloads, network, calculations | Widgets, `BuildContext` |
| `lib/features/*/presentation/screens/` | One full screen per file, with its state | Drawing details, file or network access |
| `lib/features/*/presentation/widgets/` | Visual parts of one feature | Storage, network |
| `lib/shared/widgets/` | Visual parts used by several features | Storage, network |
| `lib/core/` | Colours, theme, translations, small functions | Anything specific to one screen |

Aim for files under about 300 lines. Write a comment only when it explains why.

## Steps

### 1. Tests that describe what the app does today

The only test checks that the app opens. Before moving code, add tests that use
the whole app with a simulated player: import, loop, segments, library, groups,
next and previous, and the saved data. They must pass on the code as it is.

Add `just_audio_platform_interface` to `dev_dependencies` for the simulated
player. It is already installed, because `just_audio` uses it.

### 2. Remove what nothing uses

- The `linux`, `windows`, `macos` and `web` folders. The owner only needs Android
  and iPhone.
- `test.pen`, a design file. The owner agreed.
- Code that nothing calls, and the packages that nothing imports.

### 3. Split the main screen

`audio_looper_screen.dart` has 1797 lines and does every job. Move out:

- **`lib/services/loop_player.dart`**: the `AudioPlayer`, the position, the
  duration, the loop range, the return to the start of the loop, and skipping.
- **`lib/services/audio_library.dart`**: the saved audios, their segments and the
  groups, with every change to them, and saving.
- The visual parts, into widgets.

The screen keeps the dialogs, the navigation and the layout. Use `ChangeNotifier`,
which comes with Flutter.

Done when the screen no longer uses `AudioPlayer` or `SharedPreferences`
directly, and every test passes with the same expectations.

### 4. Split the download service

`download_service.dart` has 1196 lines. Keep the queue there, and move out the
YouTube download, the direct download, and the `.playlist.json` file that
remembers a folder.

### 5. Split the other long screens

- The list of downloads is written twice, in the YouTube screen and in the queue
  sheet. Share what is the same.
- The rename and create dialogs are the same dialog written five times.
- The library panel draws the same audio row twice.
- The Quran screens call the network directly. Move that to
  `lib/services/quran_api.dart`.

### 6. One place for the colours

`lib/core/constants/app_colors.dart` exists, but many files still write the same
colours by hand. Use it everywhere, with one name per colour.

### 7. Template leftovers

`pubspec.yaml` and `analysis_options.yaml`: remove the long example comments, and
replace "A new Flutter project."

### 8. README

It describes an older version of the app. Rewrite it, and list every file in
`lib/`.

## Do not break

- **Saved data.** The library is saved under the keys `library` and
  `audioGroups`, the language under `app_language_code`, and the favourites under
  `favorite_reciters`. Keep them and the JSON field names. The old `PrefKeys` file
  listed other names that the app never used. Using those would have emptied every
  library.
- **Folders of downloads.** `.playlist.json`, and the file names in `audios/`, let
  the app find what is already downloaded.
- **`play()` in the loop.** It returns only when playback stops. Waiting for it
  while looping back stops the loop from working again.
- **One player for the whole app.** It must keep playing when a screen closes, so
  no screen disposes of it.
- **Background playback and the widget.** `MainActivity.kt`,
  `Mp3AppWidgetProvider.kt`, the service, the receivers and the permissions in
  `AndroidManifest.xml`, and `UIBackgroundModes` in `Info.plist` look unused from
  the Dart code, but the notification and the home screen widget need them.
- **The app ID `com.example.mp3`.** Phones treat a new ID as a different app, so
  the saved audios would not carry over.

## Report after each step

- What changed, and which files were added, moved or deleted.
- The result of each check, with the output of anything that failed.
- What you did not test. Tests use a simulated player, so say clearly if the app
  was not tried on a real phone.
