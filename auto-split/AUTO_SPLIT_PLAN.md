# Auto-split plan: recognise the recitation and cut the audio, on the phone

Instructions for the AI agent working on MP360. This file is in the folder `auto-split/`, in
the root of the project. `README.md`, `CLEANUP.md` and `PLAN.md` are one level up.

| File in this folder | Used in |
|---------------------|---------|
| `auto-split-design.png` | Phase 7, the screens |
| `quran_hafs.json`, `quran_warsh.json` | Phase 2. Copy them to `assets/quran/` |
| `mushaf-design.png` | Phase 9, the mushaf |
| `uthmanic_hafs.ttf`, `uthmanic_warsh.ttf` | Phase 9. Copy them to `assets/fonts/` |

## Goal

The user opens any recitation (imported file, YouTube download or downloaded
surah) and taps **Split**. The user chooses **Hafs or Warsh**. The app finds which
ayahs are recited and when, and saves one segment for each:

| Choice | Meaning | Example: a recording of Hizb 57, in both readings |
|--------|---------|------|
| **Page** | A page of the Madani mushaf | 10 segments |
| **Rub'** | A quarter of a hizb | 4 segments |
| **Nisf** | Half of a hizb | 2 segments |
| **Hizb** | A full hizb | 1 segment |
| **Juz** | A full juz, which is two hizb | 1 segment, the first half of juz 29 |

The user can choose one or several. Everything runs on the phone: there is no server,
and the audio never leaves the phone.

```mermaid
flowchart LR
  A[Audio file] --> B[16 kHz WAV]
  B --> C[Pieces of 10 to 25 s,<br/>cut at pauses]
  C --> D[Speech model:<br/>letters + times]
  D --> E[Search in the Quran:<br/>ayahs + times]
  Q[(Hafs file or<br/>Warsh file)] --> E
  E --> G[Group by page, rub',<br/>nisf, hizb or juz]
  G --> H[Normal MP360 segments]
```

## This plan covers the whole feature, not only the tests

**The condition:** the feature is built only if the tests of phases 1 to 3 succeed.

- Phase 1 tests the model outside the app. Phases 2 and 3 add only the data, the model
  and a temporary test button, on the branch `feature/auto-split`.
- If both approvals below are given, phases 4 to 7 **write the feature into the
  application folder**, and phase 8 checks it on real phones. Phase 9 comes last.
- If a test fails or an approval is missing, **stop**. Do not start phase 4. Tell the
  owner what failed and what could be tried instead.

| Phase | Where the work goes | Status |
|-------|---------------------|--------|
| 1. Prove the model on a PC | A folder outside the project | Done, see `RESULTS.md` |
| **Owner approves the results** | | The owner asked to go on without waiting |
| 2. Add the Quran data | `assets/quran/` | Done. The owner still has to compare with a printed mushaf |
| 3. Run the model in the app | `assets/models/`, `lib/services/` | Done. Still to test on a real phone |
| **Owner approves the speed on a phone** | | The owner asked to go on. Still to test on a phone |
| 4. Find the ayahs | `lib/services/`, `test/` | Done |
| 5. Analyse a whole audio | `lib/services/`, `test/` | Done. Still to test on a real phone |
| 6. Make the segments | `lib/services/`, `test/` | Done |
| 7. Button, sheets and filters | `lib/features/`, `lib/core/l10n/` | Done. The owner still has to approve `screens-phase7.png` |
| 8. Test on real phones, then release | The owner's phones | Released as v4.8 at the owner's request. Tested on an emulator only: the tests on real phones are still to do, see `RESULTS.md` |
| 9. The mushaf in the segment player | `assets/fonts/`, `lib/features/player/` | Done. The owner still has to approve `screens-phase9.png` and read several pages |

Update this table after each phase.

## Rules

1. Read `README.md` and `CLEANUP.md` first. Keep the layers: services know nothing
   about screens, and screens do not touch files or the network.
2. Do one phase at a time, in order. Do not start the next one until every "Done
   when" line is true. Stop at the two approvals above and wait for the owner.
3. After every phase from 2 on, run `dart format lib test`, `dart analyze` and
   `flutter test --no-pub`. Existing tests must still pass.
4. **Never push to `main` without the owner's permission.** A push to `main`
   publishes a release. Work on the branch `feature/auto-split`.
5. Do not change the app ID, the keys `library` and `audioGroups`, or the existing
   JSON fields of `LoopBookmark` and `SavedAudioEntry`. That would lose users' data. A
   new optional field is allowed if old saved data still opens.
6. Never delete or change a segment that the user made.
7. Never invent a result. If something needs a real phone or a real recording, ask
   the owner to test it.

## Decisions already made

| Subject | Choice | Reason |
|---------|--------|--------|
| Model to try first | `Abdou/quran-asr-tiny` on Hugging Face | Trained on **Hafs and Warsh**, 19 MB, made for phones, MIT licence |
| Model to compare with | `tarteel-ai/whisper-base-ar-quran` | Its page calls it old and archived, and mentions no Warsh |
| Engine | `sherpa_onnx` (Apache 2.0) | Its Flutter package runs the first model without converting it, and gives a time for each letter |
| Quran data | **Two files** in the app, Hafs and Warsh, already made | Ayah numbers, pages and rub' limits are different |
| Pages | King Fahd Madani mushaf of each reading, 604 pages | Owner's choice |
| Hafs or Warsh | **The user chooses with a switch.** No detection from the sound | The letters are 99.5% the same, so guessing would often be wrong |
| Precise alignment | Not now | Only if the cuts are wrong in phase 8 |

**Why two files.** Compared with Hafs, 29 of 604 pages, 57 of 240 rub', 23 of 120 nisf and
5 of 60 hizb start at another ayah in Warsh. For the juz, only juz 4 does. In Hizb 57, rub' 1
ends at 67:30 in Hafs, but at 68:18 in Warsh.

**Most pages hold the same text in both mushafs, but the ayah numbers can differ.** This is
normal, not a mistake in the files:

| Page | Hafs | Warsh | |
|------|------|-------|---|
| 3 | 2:6 to 2:16 | 2:5 to 2:15 | Same text. Warsh counts the first two ayahs of Al-Baqarah as one |
| 121 | starts at 5:77 | starts at 5:80, which is 5:78 in Hafs | One of the 29 pages that really start elsewhere |

So always take the page, the rub' and the ayah number from the file of the chosen reading.
Never calculate Warsh from the Hafs file, or the opposite.

---

## Phase 1. Prove the model on a PC

No Flutter in this phase. The question is only: does the model write the right words?

**Do**

1. In a folder outside the project, get the model:

   ```sh
   pip install -U sherpa-onnx numpy soundfile huggingface_hub
   hf download Abdou/quran-asr-tiny --local-dir quran-asr-tiny
   ```

2. Ask the owner for at least 10 recordings, some in Hafs and some in Warsh: a short
   surah, one longer than 10 minutes, a YouTube recitation, a phone recording, and a
   file with several surahs. Note which ayahs are recited in each one. Use at least two
   reciters who are not in the model's training data.

3. Convert each one:

   ```sh
   ffmpeg -i input.mp3 -ar 16000 -ac 1 -c:a pcm_s16le test.wav
   ```

4. Cut it into pieces under 25 seconds at the pauses, and run the model on each piece:

   ```python
   rec = sherpa_onnx.OfflineRecognizer.from_zipformer_ctc(
       model="quran-asr-tiny/model.int8.onnx",
       tokens="quran-asr-tiny/tokens.txt", num_threads=2)
   stream = rec.create_stream()
   stream.accept_waveform(16000, samples)
   rec.decode_stream(stream)
   print(stream.result.text, stream.result.timestamps)
   ```

5. Run Tarteel's model on the same pieces, to compare.

**Test**

- [ ] Word error rate for each recording and each model. Note if Warsh is worse.
- [ ] Listen to 10 ayah starts and note how far each time is from the truth.

**Done when** the owner has seen these numbers in a table and approved.

| Words wrong | Decision |
|-------------|----------|
| Up to 15% | Continue |
| 15% to 25% | Try the full `model.onnx` (66 MB), or the other model |
| Above 25% | Stop, and look for another model |

---

## Phase 2. Add the Quran data

**The two files are already made.** They are in this folder: `quran_hafs.json`
and `quran_warsh.json`. Each has one entry per ayah, in the order of the Quran:

```json
{"s":67,"a":1,"t":"...","p":562,"r":225}
```

`s` surah, `a` ayah, `t` Uthmani text with harakat and the signs ۞ and ۩, `p` page, `r` rub' from 1 to 240. The
rest is calculated: nisf = (r + 1) ~/ 2, hizb = (r + 3) ~/ 4, juz = (r + 7) ~/ 8.

**Where the data comes from**

| | Hafs | Warsh |
|---|---|---|
| Text | King Fahd Complex, `hafsData_v18.json` | King Fahd Complex, `warshData_v10.json` |
| Pages, rub' | `quran-meta/hafs` | `quran-meta/warsh` |

The texts are in `github.com/thetruetruth/quran-data-kfgqpc`. `quran-meta` is an npm package
(MIT). The quran.com API was not used for Warsh: no Warsh option was found in its
documentation. The Hafs pages follow quran.com (`mushaf=1`). The newer King Fahd edition puts
56 ayahs on another page, so do not "correct" them.

**Do**

1. Copy the files to `assets/quran/` and add them to `assets` in `pubspec.yaml`. The app
   never downloads them.
2. Write the cleaning code that turns `t` into the letters that the model writes: no
   harakat, no ۞ or ۩, Uthmani spelling. Follow the code in the model's `code/` folder. Do not use
   modern spelling, because fewer words would match.
3. Before a release, show the owner the terms of use of the King Fahd texts.

**Test** (`test/quran_data_test.dart`)

- [ ] Hafs has 6236 ayahs and Warsh has 6214. Both have 114 surahs, 604 pages and 240
      rub', with none missing.
- [ ] Hafs: page 2 is 2:1 to 2:5, page 3 is 2:6 to 2:16, page 562 is 67:1 to 67:12.
- [ ] Warsh: page 2 is 2:1 to 2:4, page 3 is 2:5 to 2:15, page 562 is 67:1 to 67:13.
- [ ] Rub' 225 to 228 start at 67:1, 68:1, 69:1 and 70:19 in Hafs, and at 67:1, 68:19,
      69:18 and 70:40 in Warsh.
- [ ] Juz 2, 29 and 30 start at 2:142, 67:1 and 78:1 in Hafs, and at 2:141, 67:1 and 78:1 in
      Warsh.
- [ ] Pages and rub' never go down from one ayah to the next. No text is empty, also after
      cleaning.

**Done when** all of these pass, and the owner has compared 3 random pages and 3 random
rub' of each reading with a printed mushaf.

---

## Phase 3. Run the model in the app

**Do**

1. Add `sherpa_onnx` at its latest 2.x version. It needs iOS 13, and the project
   targets iOS 12, so raise it and tell the owner.

2. Add `ffmpeg_kit_flutter_new_min` to convert MP3, M4A and MP4 to WAV. Check the
   lowest Android and iOS versions it accepts, and its licence. If it needs a higher iOS
   version than 13, tell the owner which iPhones will no longer work.

3. Put `model.int8.onnx` and `tokens.txt` in `assets/models/`.

4. Write `lib/services/recitation_model.dart`. The engine needs real files, so copy the
   model from the assets to the app support folder once. Copy to a `.part` name, then
   rename it, so that an interrupted copy is never used.

   ```dart
   initBindings(); // once in every isolate that uses it
   final recognizer = OfflineRecognizer(OfflineRecognizerConfig(
     model: OfflineModelConfig(
       zipformerCtc: OfflineZipformerCtcModelConfig(model: modelPath),
       tokens: tokensPath,
       numThreads: 2,
     ),
   ));
   final stream = recognizer.createStream();
   stream.acceptWaveform(samples: samples, sampleRate: 16000);
   recognizer.decode(stream);
   final result = recognizer.getResult(stream); // tokens and timestamps
   stream.free();
   ```

   Run it in an isolate, and call `recognizer.free()` when the work ends.

5. Join the letters into words. A word starts at the time of its first letter.

6. Put the engine behind a small interface, so tests can use a fake one.

7. Add a temporary debug button that prints the text and the time taken for one
   recording. Remove it in phase 7.

**Test** (owner, on a real phone, with a **release** build)

- [ ] The text is close to what the PC gave in phase 1.
- [ ] Time to analyse 1 minute and 10 minutes of audio.
- [ ] The app stays smooth, and the current audio keeps playing.
- [ ] Size of the APK before and after.
- [ ] GitHub still builds the APK and the iPhone file from the branch.

**Done when** the owner approves the speed. Aim for 10 minutes of audio in under 2
minutes. If it takes more than 5, stop and discuss it.

---

## Phase 4. Find the ayahs

Write `lib/services/ayah_matcher.dart`, in pure Dart with no Flutter and no plugin.

**Do**

1. **Find the ayahs.** Search in the file of the chosen reading. Search the whole Quran,
   not one surah: a hizb or a video can contain several surahs. Port the Python code in the
   appendix. It looks for groups of 3 words, then keeps the longest chain that follows the
   order of the Quran.

2. **Times.** An ayah starts at its first matched word and ends at its last one. If the
   first or last word was missed, use the neighbouring heard word. An ayah missing
   between two found ones was recited but not heard well: give it the time between its
   neighbours, and mark it as uncertain.

3. If fewer than 30% of the heard words match, return "not recognised". Never guess.

4. Run it in an isolate, so the app does not freeze.

**Test** (`test/ayah_matcher_test.dart`). Build the heard words from the two data
files, and damage 0%, 6% and 15% of them with a fixed random seed. Do every test in Hafs
and in Warsh.

- [ ] Al-Mulk with isti'adha and basmala in front, which must not become ayahs.
- [ ] A recording that starts inside a surah.
- [ ] Ar-Rahman, where the same ayah comes back 31 times.
- [ ] The reciter goes back and repeats 20 words.
- [ ] Al-Ikhlas, Al-Falaq and An-Nas in one file. All of Juz 30.
- [ ] Ya-Sin followed by Al-Mulk, which are far apart.
- [ ] Al-Kawthar, the shortest surah.
- [ ] Ordinary Arabic speech, random words and silence: "not recognised".
- [ ] Warsh words with the Hafs file, and the opposite: the right place is still found.

**Done when** no wrong ayah is returned, and at most 15% of ayahs are missing at 15%
damage.

---

## Phase 5. Analyse a whole audio

Write `lib/services/recitation_analyser.dart`. It connects phases 3 and 4.

**Do**

1. Convert the audio to a 16 kHz mono WAV in the temporary folder. An audio that plays
   from the internet (`isOnline`) must be downloaded first: say so to the user.
2. Cut it into pieces of 10 to 25 seconds at the quietest pauses, by measuring the volume
   every 20 ms. If there is no pause, cut at 28 seconds. Read the WAV in parts: one hour
   is about 115 MB.
3. Run the model on the pieces in order, and add the start of the piece to every time.
   This also gives real progress and a working Cancel.
4. Join all the words, then find the ayahs once, on the whole list.
5. Return the heard words, and the ayahs with their times, or a clear error.
   Always delete the temporary files, also after an error or a cancel.

**Test** (with the fake engine)

- [ ] Times are right for the third piece, not only for the first.
- [ ] An ayah cut between two pieces is found once, with the right start and end.
- [ ] Cancel stops before the next piece. No temporary file is left.
- [ ] An engine error in the middle gives a message, not a crash.
- [ ] Silence, and an audio shorter than one second.

**Done when** the tests pass, and the phase 1 recordings give the right ayahs on a real
phone.

---

## Phase 6. Make the segments

Write `lib/services/auto_segments.dart`. It takes the ayahs and the chosen divisions, and
returns a list of `LoopBookmark`.

**Do**

1. Group ayahs that **follow each other** and have the same page, rub', nisf, hizb or juz.
2. A segment starts at its first ayah and ends at its last ayah. Add 200 ms at the end,
   without going past the next ayah or the end of the audio.
3. Names: `Page 562`, `Hizb 57, rub' 1`, `Hizb 57, nisf 2`, `Hizb 57`, `Juz 29`. The second line
   of the row shows the ayahs before the times: `67:1 to 67:30, 00:04 - 07:12`.
   Calculate it, or save it in a new optional field.
4. **IDs hold the kind**, so the filters need no change to the saved data:
   `auto-page-<time>-<number>`, `auto-rub-…`, `auto-nisf-…`, `auto-hizb-…`,
   `auto-juz-…`. Any other ID is a segment made by the user. The app uses the current
   millisecond as an ID today, which would be the same for segments made together.
5. Add them after the user's segments, in this order: juz, hizb, nisf, rub', page.
6. If the audio already has segments of that kind, in either reading, ask before replacing
   them, and replace only that kind.
7. Save with `AudioLibrary.update`, on the audio that was **analysed**. The user may have
   opened another one meanwhile.
8. Save the reading and the start and end of every ayah with the audio, in one new optional
   field. Phase 9 needs them to follow the recitation, without listening again.

**Test**

- [ ] Hizb 57 gives 10 pages, 4 rub', 2 nisf, 1 hizb and 1 juz, with the right limits, in Hafs and
      in Warsh.
- [ ] All of juz 30 gives 1 juz and 2 hizb. Hizb 58 and 59 together give 2 juz, each with its
      own ayahs.
- [ ] Two surahs on the same page give one segment for that page.
- [ ] A recording that starts in the middle of a rub' gives a part of it, with the right
      ayahs on the second line.
- [ ] All IDs are different. The user's segments are unchanged.
- [ ] Doing it twice does not make duplicates.
- [ ] The segments and the ayah times are still there after closing and opening the app.
- [ ] A library saved by the old version still opens.

**Done when** the tests pass.

---

## Phase 7. Button, sheets and filters

The design is in `auto-split-design.png`. It uses the app's own colours, font and sizes.
The owner has chosen, so do not build the other ideas:

| Part of the picture | Owner's choice |
|---------------------|----------------|
| 1. Where the split button goes | **Button A**, in the header |
| 2. After the tap | The three screens, in this order: choose, listen, check and save |
| 3. How the list shows the segments | **List C**, one filter menu |

![The design](auto-split-design.png)

### The button

- A green **Split** button with scissors, on the right of "Saved Segments". The search
  box becomes a search icon that opens the box when tapped, so no height is lost.
- Hidden when no audio is open. Disabled during an analysis.

### Sheet 1: Split this audio by

- **Reading: Hafs or Warsh**, a switch at the top. It decides which file is used. If the audio
  came from the Quran browser, the reading of its reciter is selected (`riwayaOf` in
  `quran_api.dart`). Otherwise it is the last one that the user chose. The first time, Hafs.
- Five rows with a checkbox: **Page**, **Rub'**, **Nisf**, **Hizb**, **Juz**. One or more can be
  chosen. The last choice is remembered.
- A row that is already done says "Already saved, 4 segments".
- **Start** does nothing until something is chosen. **Cancel** closes.

### During the analysis

- A small card above the list: "Finding the ayahs, 42%", a progress bar and **Cancel**.
- The user can keep listening and use the rest of the app. Only one analysis at a time.

### Sheet 2: check, then save

- What was found, and in which reading: "Hizb 57 found, Al-Mulk to Nuh, five surahs, in
  Hafs".
- The five rows again, now with the real number of segments.
- A yellow message for ayahs that were hard to hear.
- **Save 14 segments** or **Discard**.

### The list, with its filter menu (list C)

- Under the title, on the left, one button: **Show: All** with an arrow. On the right, the
  number of segments shown, such as "20 segments".
- Tapping it opens a menu over the list, with the number beside each choice: **All, Page,
  Rub', Nisf, Hizb, Juz, Mine**. The current choice is highlighted.
- Choosing one closes the menu, filters the list and changes the button, for example to
  "Show: Rub'". Tapping outside, or the Android back button, closes the menu.
- **All** shows everything, in the saved order. **Mine** shows only the segments that the
  user made.
- The button appears only when the audio has automatic segments. A choice with no segment
  is hidden. After saving, the first new kind is selected.
- The filter and the search work together. The segment being repeated stays green in
  every filter.
- Moving segments works only in **All** with an empty search, as today.
- In the segment player, Next and Previous stay inside the chosen filter. In "Rub'", Next
  goes to the next rub', not to a page.

### Do

1. Put new widgets in `lib/features/auto_split/presentation/`. The filter menu belongs to
   `segment_list.dart`. The main screen is `audio_looper_screen.dart`.
2. Keep the heard words in memory while the audio is open. Choosing another division or the
   other reading then takes a moment, and does not listen again.
3. Write every text in `app_en.arb` and `app_ar.arb`. Use `AppColors`.
4. Remove the debug button of phase 3. Update `README.md`.

**Test** (widget tests with the fake engine)

- [ ] Choose page and rub', save, and see 14 new segments plus the user's own.
- [ ] The menu opens, closes on a choice, on a tap outside and with the back button.
- [ ] Each filter shows the right segments and number. "All" shows every one.
- [ ] Filter and search together. Moving is off in a filter.
- [ ] Next and Previous stay inside the filter.
- [ ] The switch: Warsh gives the Warsh names, ayahs and times, with no second analysis. The
      last choice is remembered. A Warsh reciter from the Quran browser selects Warsh.
- [ ] Delete the last segment of a kind while its filter is selected: the list goes back
      to "All".
- [ ] Cancel during the analysis, and Discard at the end: nothing is saved.
- [ ] "Not recognised" and "download it first" show a clear message.
- [ ] Open another audio during the analysis: the segments go to the right one.
- [ ] An audio with no automatic segment looks as it does today, apart from the button.
- [ ] Everything reads well in Arabic, from right to left, and on a small phone.

**Done when** the tests pass, and the owner has approved screenshots of each state.

---

## Phase 8. Test on real phones, then release

The owner does this. The agent prepares the build and fixes what is found.

- [ ] The 10 recordings of phase 1, by page, rub', nisf, hizb and juz. For each cut, note how
      far it is from the right place.
- [ ] An imported MP3, a YouTube download and a downloaded surah.
- [ ] Airplane mode: everything works.
- [ ] A 1-hour recording: no crash. Note the time, battery used and heat.
- [ ] Screen off, and a phone call, during the analysis. On iPhone the system may pause
      it. It must continue or fail with a message, never stay blocked.
- [ ] An older or cheaper Android phone.
- [ ] Update from the previous version: the library and segments are still there. The app
      has no permanent signing key yet (see `PLAN.md`), so solve that first, or users may
      have to uninstall and lose their library.

**Done when** at least 9 cuts out of 10 are within half a second of the right place, no
segment has the wrong ayahs, and the owner approves the release. Only then merge into `main`.

---

## Phase 9. The mushaf in the segment player

Do this after phase 8, on its own branch, `feature/mushaf-view`. The design is in
`mushaf-design.png`.

![The mushaf](mushaf-design.png)

### What the owner wants

The segment player (`segment_player_screen.dart`) has a large square with a music note in the
middle. A **switch** replaces it with the mushaf. With the switch off, the screen stays
**exactly as it is today**.

### The switch

- At the top right, two icons: a music note for the normal view, and an open book for the
  mushaf. The choice is remembered.
- It works for every kind of segment: page, rub', nisf, hizb, juz, and the user's own.
- If the ayahs of the audio are not known, the book is grey. Tapping it says "Split this
  audio first to see the mushaf".

### The mushaf view

- **It is the whole mushaf, and it opens exactly at the beginning of the segment.** The user
  can scroll up and down to any other page. For a rub' that starts in the middle of a page,
  it opens at that ayah, not at the top of the page.
- The text comes from the data file of the segment's reading, Hafs or Warsh, with its own
  font. Nothing is downloaded.
- The text of the segment is white. The rest of the mushaf is grey, but easy to read.
- **The ayah being recited has a green background**, and the view follows it. If the user
  scrolls, it stops following. It starts again after 5 seconds, or when another segment
  starts.
- Next and Previous open the beginning of the other segment.
- A surah starts with its name in a frame, then the basmala on its own line. There is no
  basmala line before At-Tawbah. In the Hafs file the basmala of Al-Fatiha is ayah 1, so do not
  write it twice. In Warsh it is not counted, so write the line.
- After each ayah comes its number, in Arabic digits. These fonts draw the circle around it.
- After each page comes a thin line with the page number.
- The name, the slider and the buttons stay under it, with less space between them, so the
  mushaf gets more room.
- It uses the app's dark colours, not the picture of a printed page.

**Known limit:** the pages hold the right ayahs, but the lines do not break where the printed
mushaf breaks them. The data has no line for each word. An exact copy of the printed page
would need page images or page fonts, which is another project.

### Do

1. Copy both fonts to `assets/fonts/`, and declare them in `pubspec.yaml` as `UthmanicHafs`
   and `UthmanicWarsh`. **Do not change or convert the font files:** their licence allows free
   use and distribution, but no changes and no sale.
2. Write `lib/services/mushaf.dart`: loads one data file, and gives the ayahs of a page and
   the place of an ayah. Load it once, in an isolate.
3. Write `lib/features/player/presentation/widgets/mushaf_view.dart` and
   `cover_switch.dart`. `_buildCover()` stays for the normal view.
4. Build only the pages near the screen, never the 604 at once. To open exactly at the
   segment, use a `CustomScrollView` with a `center` key: the text before the segment goes
   above the centre, and the rest below. No height needs to be guessed.
5. Use `Text.rich` from right to left, justified, one `TextSpan` per ayah.
6. Find the current ayah from the position of the player and the times saved in phase 6.
   Rebuild only when the ayah changes, not at every tick.
7. Write the texts in `app_en.arb` and `app_ar.arb`.

### Test

- [ ] With the switch off, a screenshot is the same as before, apart from the switch.
- [ ] `Page 562` opens at 67:1 in Hafs and in Warsh.
- [ ] `Hizb 57, rub' 2` opens at 68:1 in Hafs, in the middle of page 564, and at 68:19 in Warsh.
- [ ] Scrolling up from there shows the end of Al-Mulk. Scrolling reaches pages 1 and 604.
- [ ] The green ayah changes at the right time, also after a jump of 5 seconds and when the
      segment starts again.
- [ ] Scrolling by hand is not interrupted while the audio plays.
- [ ] At-Tawbah has no basmala, and Al-Fatiha has it once, in both readings.
- [ ] No empty box instead of a letter, on every page of both files.
- [ ] An audio that was never split: the book is grey, with its message.
- [ ] A small phone, a large text size in the phone settings, and the app in Arabic.
- [ ] Owner, on a real phone: scrolling is smooth, and 3 pages of each reading compared with
      a printed mushaf have the same words and signs.

**Done when** the tests pass, and the owner has read several pages and approved. An error in
the text of the Quran is never acceptable: if one is found, stop and tell the owner.

## Later, only if needed

1. **The mushaf exactly as printed:** the same lines as the printed page.
2. **Cuts are a little off:** move each cut to the middle of the nearest pause, within
   one second. Phase 5 already measures the pauses.
3. **Detect the reading by itself:** a small model that listens to the sound. In a 2025
   study, Riwaya-ID, this was right 82% of the time.
4. **Still not precise:** forced alignment. This is a large job on a phone.

## Appendix: tested reference for phase 4

This Python code was tested on the full Hafs text (77,429 words) with artificial
mistakes, not with a real model. Port it to Dart, and test it again with
Warsh.

| Words damaged | Wrong ayahs | Missed ayahs | Found ayahs that start on the exact word |
|---|---|---|---|
| 6% | 0 of 2250 | 0.7% | 98% to 100%, depending on the recording |
| 15% | 0 of 2250 | 5.3% | 91% to 100%, depending on the recording |
| 25% | 1 of 2250 | 15.2% | 81% to 100%, depending on the recording |

```python
from bisect import bisect_left
from collections import Counter, defaultdict

# words[j]   = cleaned word j of the whole Quran, in order
# ayah_of[j] = index in the data file of the ayah that contains word j

def build_index(words):
    index = defaultdict(list)
    for j in range(len(words) - 2):
        index[tuple(words[j:j + 3])].append(j)
    return index

def match(heard, words, ayah_of, index, jump=8, look_back=400):
    """heard: cleaned words from the model.
    Returns {ayah index: [(place in heard, place in Quran), ...]}."""
    # 1. Every place where 3 heard words in a row exist in the Quran
    anchors = [(i, j) for i in range(len(heard) - 2)
                      for j in index.get(tuple(heard[i:i + 3]), [])]
    if not anchors:
        return {}

    # 2. The best chain of anchors. Moving on normally is free, a small shift
    #    costs a little, and a jump to another place costs `jump`.
    score, previous, best_so_far = [], [], []
    for k, (i, j) in enumerate(anchors):
        best, prev = 1.0, -1
        p = bisect_left(best_so_far, (i, -1, -1)) - 1
        if p >= 0 and best_so_far[p][1] - jump + 1 > best:
            best, prev = best_so_far[p][1] - jump + 1, best_so_far[p][2]
        for q in range(k - 1, max(-1, k - look_back), -1):
            i2, j2 = anchors[q]
            if i2 < i and j2 < j:
                s = score[q] + 1 - min(jump, 0.5 * abs((j - j2) - (i - i2)))
                if s > best:
                    best, prev = s, q
        score.append(best)
        previous.append(prev)
        if not best_so_far or best > best_so_far[-1][1]:
            best_so_far.append((i, best, k))

    # 3. Walk back along the chain: heard word -> Quran word
    pairs, k = {}, max(range(len(score)), key=score.__getitem__)
    while k >= 0:
        i, j = anchors[k]
        for d in range(3):
            pairs.setdefault(i + d, j + d)
        k = previous[k]

    # 4. Misheard words between two sure ones, when the counts agree
    known = sorted(pairs)
    for a, b in zip(known, known[1:]):
        if b - a > 1 and pairs[b] - pairs[a] == b - a:
            for d in range(1, b - a):
                pairs[a + d] = pairs[a] + d

    # 5. Keep the ayahs where at least half of the words were found
    size, found = Counter(ayah_of), defaultdict(list)
    for i, j in sorted(pairs.items()):
        found[ayah_of[j]].append((i, j))
    return {a: v for a, v in found.items()
            if len({j for _, j in v}) >= max(1, size[a] / 2)}
```
