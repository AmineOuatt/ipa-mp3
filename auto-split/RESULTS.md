# Results of the auto split

What was tested, phase by phase, with the real numbers. Weak results are here too.
What only you can test, on a real phone, is at the end of each phase.

## Phase 1. The model on a PC

**Decision: continue.** 13.9% of the words are wrong. The limit in the plan is 15%.

There were no recordings, so 10 recitations were downloaded from mp3quran.net. Their
reciters are not in the training data of the model. mp3quran.net also publishes the exact
time of every ayah, and these times were used as the truth. Two more recordings were made
from them, with echo, noise and a narrow sound, to be like a phone recording.

| Recording | Reading | Length | Words wrong | Ayahs found | Wrong ayahs | Starts within 0.5 s |
|---|---|---|---|---|---|---|
| Raad Al Kurdi, Hizb 57 | Hafs | 27 min | 13.7% | 186 of 206 | 0 | 89% |
| Omar Al-Qazabri, Hizb 57 | Warsh | 30 min | 5.0% | 207 of 209 | 0 | 95% |
| Islam Sobhi, 112 to 114 | Hafs | 1.6 min | 31.0% (1) | 14 of 15 | 0 | 64% |
| Laayoun El Kouchi, 112 to 114 | Warsh | 1 min | 13.8% | 13 of 15 | 0 | 92% |
| Bandar Balilah, 87 | Hafs | 1.8 min | 12.5% | 18 of 19 | 0 | 100% |
| Idrees Abkr, 55 | Hafs | 10 min | 13.4% | 72 of 78 | 0 | 95% |
| Mohammad Rifat, 81 (2) | Hafs | 7.5 min | **96.2%** | **0 of 29** | **1** | - |
| Rachid Belalia, 55 | Warsh | 8.6 min | 11.8% | 69 of 77 | 0 | 91% |
| Benkirane, 108 | Warsh | 17 s | 20.0% (2 words of 10) | 3 of 3 | 0 | 100% |
| Mustapha Gharbi, 87 | Warsh | 1.6 min | 19.4% | 19 of 19 | 0 | 94% |
| Like a phone recording, 87 | Hafs | 1.8 min | **27.8%** | 15 of 19 | 0 | 93% |
| Like a phone recording, 87 | Warsh | 1.6 min | **41.7%** | 13 of 19 | 0 | 84% |
| **All** | | | **13.9%** | | | |

1. He recites a part of 112 twice. The repeated words count as wrong.
2. A very old recording. The model understands almost nothing of it.

These ayahs were found by the Python code of the plan. The code of the app finds more:
see phase 4.

- **Warsh is not worse than Hafs.**
- **Starts are precise:** most are 0.02 to 0.07 seconds from the truth.
- **Ends are less precise:** the model stops 0.3 to 0.7 seconds before the voice does. Going
  on until the voice is silent puts 90% of the ends within half a second. Phase 5 does this.
- **Weak:** very old recordings do not work, and noisy phone recordings are much worse than
  studio ones.
- **Best way to cut:** pieces of 10 to 25 seconds. Shorter ones gave 14.7% and 16.8%.
- **The large model (66 MB) is not better:** 14.0% to 14.4%. The app uses the small one, 19 MB.
- **Speed on this PC:** 20 to 35 times faster than the audio.

**Compared with Tarteel's public model** (`tarteel-ai/whisper-base-ar-quran`), on the first
minute of each recording. Words wrong:

| Recording | Reading | Our model | Tarteel's |
|---|---|---|---|
| Idrees Abkr, 55 | Hafs | 17.9% | **12.8%** |
| Bandar Balilah, 87 | Hafs | 18.4% | **10.5%** |
| Raad Al Kurdi, Hizb 57 | Hafs | 12.3% | 12.3% |
| Islam Sobhi, 112 to 114 | Hafs | 37.0% | 37.0% |
| Mohammad Rifat, 81 | Hafs | **69.2%** | 115.4% |
| Like a phone recording, 87 | Hafs | **31.6%** | 84.2% |
| Rachid Belalia, 55 | Warsh | **9.3%** | 25.6% |
| Omar Al-Qazabri, Hizb 57 | Warsh | **15.4%** | 21.2% |
| Mustapha Gharbi, 87 | Warsh | **15.7%** | 25.5% |
| Benkirane, 108 | Warsh | 28.6% | **7.1%** |
| Laayoun El Kouchi, 112 to 114 | Warsh | 28.6% | **22.9%** |
| Like a phone recording, 87 | Warsh | **43.8%** | 56.2% |
| **All** | | **24.4%** | 31.2% |

- These numbers are higher than in the first table, because the parts are short and the basmala
  is counted. A result over 100% means that the model wrote more wrong words than there are words.
- Our model is better on most Warsh recordings and on noisy sound. Tarteel's is better on
  some clean Hafs ones.
- Tarteel's needs about as long as the audio itself on this PC. Ours is 15 to 35 times faster.

**For you to test:** a real phone recording and a YouTube recitation. None was tested here.

## Phase 2. The Quran data

All 8 tests pass (`test/quran_data_test.dart`):

- Hafs has 6236 ayahs and Warsh has 6214. Both have 114 surahs, 604 pages and 240 rub'.
- The pages, rub' and juz named in the plan start at the right ayah in both readings.
- No text is empty, also after the harakat are removed.

**For you to do:**

- [ ] Compare 3 pages and 3 rub' of each reading with a printed mushaf.
- [ ] Read the terms of use of the King Fahd texts before a release.

## Phase 3. The model in the app

**It gives the same result as on the PC.** The code of the app and the Python code of phase 1
heard exactly the same words, at the same times, in 2 recordings (124 words). This was
tested with the real model on this PC.

- The model, 19 MB, is inside the app. Nothing is downloaded.
- `ffmpeg_kit_flutter_new_min` converts the audio. Its licence is LGPL 3.0.
- **Android:** nothing changes. It needs Android 7, and the app already needed it.
- **iPhone:** the app now needs **iOS 15**, before it was iOS 12. iPhones that stay on iOS 12
  lose the app: 5s, 6 and 6 Plus. Every iPhone that has iOS 13 or 14 can update to 15.
- A temporary button, "Test the model", shows the words and the time taken. Phase 7 removes it.

The size of the app, and the tests on a phone, are in phase 8.

## Phase 4. Finding the ayahs

All 63 tests pass (`test/ayah_matcher_test.dart`), in Hafs and in Warsh, with 0%, 6% and 15% of
the words damaged: **no wrong ayah, and never more than 15% missing.**

The code of the app was also run on the words that the model really heard in phase 1:

| Recording | Ayahs found | Wrong ayahs | Marked "hard to hear" | Starts within 0.5 s |
|---|---|---|---|---|
| Raad Al Kurdi, Hizb 57 | **206 of 206** | 0 | 26 | 83% |
| Omar Al-Qazabri, Hizb 57 (Warsh) | **209 of 209** | 0 | 2 | 95% |
| Islam Sobhi, 112 to 114 | 15 of 15 | 0 | 1 | 60% (1) |
| Laayoun El Kouchi, 112 to 114 (Warsh) | 15 of 15 | 0 | 2 | 93% |
| Bandar Balilah, 87 | 19 of 19 | 0 | 2 | 95% |
| Idrees Abkr, 55 | 78 of 78 | 0 | 7 | 88% |
| Mohammad Rifat, 81 (very old) | "Not recognised" | 0 | - | - |
| Rachid Belalia, 55 (Warsh) | 77 of 77 | 0 | 8 | 86% |
| Benkirane, 108 (Warsh) | 3 of 3 | 0 | 0 | 100% |
| Mustapha Gharbi, 87 (Warsh) | 19 of 19 | 0 | 1 | 100% |
| Like a phone recording, 87 | 19 of 19 | 0 | 6 | 89% |
| Like a phone recording, 87 (Warsh) | 17 of 19 | 0 | 6 | 71% |

1. He recites a part of 112 twice, and the published times count only one of them.

- The very old recording is now refused, and gives no wrong ayah.
- More ayahs are found than in phase 1. The code of the plan was extended: it also finds the first
  and the last ayah when they are badly heard, and ayahs that the model writes as one word.
- **Weak:** an ayah "hard to hear" has only an estimated time. It can be 1 to 5 seconds wrong.

## Phase 5. Analysing a whole audio

All 11 tests pass (`test/recitation_analyser_test.dart`): right times in every piece, an ayah cut
between two pieces, cancel, errors, silence, very short audio, and no temporary file left.

Then the whole analysis of the app was run with the **real model** on this PC. Only the
conversion from MP3 was done before, because FFmpeg needs a phone.

| Recording | Ayahs found | Wrong | Starts within 0.5 s | Ends within 0.5 s | Time needed |
|---|---|---|---|---|---|
| Bandar Balilah, 87 | 19 of 19 | 0 | 95% | 37% (1) | 7 s for 109 s |
| Laayoun El Kouchi, 112 to 114 (Warsh) | 15 of 15 | 0 | 93% | 80% | 4 s for 58 s |
| Islam Sobhi, 112 to 114 | 15 of 15 | 0 | 60% | 60% | 6 s for 96 s |
| Benkirane, 108 (Warsh) | 3 of 3 | 0 | 100% | 100% | 2 s for 17 s |
| Mustapha Gharbi, 87 (Warsh) | 19 of 19 | 0 | 100% | 95% | 5 s for 97 s |
| Like a phone recording, 87 | 19 of 19 | 0 | 89% | 42% (1) | 5 s for 109 s |
| Like a phone recording, 87 (Warsh) | 17 of 19 | 0 | 82% | 76% | 5 s for 97 s |
| Omar Al-Qazabri, Hizb 57 (Warsh) | **209 of 209** | 0 | 95% | 90% | 59 s for 30 min |
| Raad Al Kurdi, Hizb 57 | **206 of 206** | 0 | 86% | 81% | 56 s for 27 min |
| Idrees Abkr, 55 | 78 of 78 | 0 | 90% | 90% | 22 s for 10 min |
| Rachid Belalia, 55 (Warsh) | 77 of 77 | 0 | 86% | 87% | 17 s for 9 min |
| Mohammad Rifat, 81 (very old) | "Not recognised" | 0 | - | - | 15 s for 7 min |

1. The echo of the mosque goes on after the voice, so the ayah ends about half a second later
   than the published time. Nothing is cut, and it never goes into the next ayah.

## Phase 6. The segments

All 16 tests pass (`test/auto_segments_test.dart`):

- Hizb 57 gives 10 pages, 4 rub', 2 nisf, 1 hizb and 1 juz, with the right limits in both readings.
- Juz 30 gives 1 juz and 2 hizb. Hizb 58 and 59 together give 2 juz.
- Your own segments never change. Splitting again replaces only the same kind.
- Everything is still there after closing the app, and an old library still opens.

Added to the plan: a reciter who goes back a few ayahs to repeat them does not make the same
page twice.

## Phase 7. The button, the sheets and the filters

All 15 tests of the screens pass (`test/auto_split_screen_test.dart`), and all 121 other tests of the
app too. They cover every point of the plan: the menu, the filters with the search, Next and
Previous, the switch, cancel, discard, the messages, another audio opened during the analysis,
Arabic, and a small phone (360 x 640).

**For you to approve:** the pictures of each screen, in English and in Arabic, in
`screens-phase7.png`. The font in the pictures is not the font of the app.

- A surah that is downloaded or used from the Quran browser now keeps the reading of its reciter.
  Audios that were downloaded before this version do not have it: for them, the last choice is
  selected.
- If you split again by the same division, the app asks before it replaces the segments.
- Segments can only be moved in "All" without a search, so their handles are hidden in the other
  cases.
- **Found, but not changed:** on a very narrow phone (320 pixels, such as the first iPhone SE), two
  older parts of the app are 2 to 8 pixels too wide: the buttons under the waveform and the top
  of the library.

## Phase 9. The mushaf

Done before phase 8, so that the app that is tested and released has everything.

All 12 tests pass (`test/mushaf_test.dart`), and all 137 other tests of the app too:

- Page 562 opens at 67:1 in both readings. Hizb 57, rub' 2 opens at 68:1 in Hafs, in the
  middle of page 564, and at 68:19 in Warsh. The end of Al-Mulk is just above.
- Scrolling reaches pages 1 and 604.
- The green ayah is the recited one, also after a jump of 5 seconds, a jump far away and when the
  segment starts again. Scrolling by hand is not interrupted. After 5 seconds it follows again.
- At-Tawbah has no basmala, and Al-Fatiha has it once.
- **Both fonts have every letter and sign of their text**, on all 604 pages.
- An audio that was never split: the book is grey, with its message.
- A small phone with large text, in English and in Arabic.
- With the switch off, every pixel is the same as before, except the switch.

**A bug found and corrected.** It was already in v4.7: after Next in the segment player, the main
screen still repeated the old segment, so the audio jumped back to it. Now the segment player
repeats its own segment, and the main screen goes on with the last one
(`test/segment_player_test.dart`).

**For you to do:**

- Approve the pictures in `screens-phase9.png`.
- On a real phone: is scrolling smooth?
- Compare 3 pages of each reading with a printed mushaf, and read several others. The words come
  from the files of the King Fahd Complex and are not changed, but only a reader can approve them.

**Known limits:**

- The pages hold the right ayahs, but their lines do not break where the printed ones do.
- An ayah that is taller than the screen, such as 2:282, does not scroll by itself while it is
  recited.

## Phase 8. The app on an emulator, and the release

**No real phone was used.** The release build ran on an Android 17 emulator on this PC, in
airplane mode:

| Test | Result |
|---|---|
| MP3 of 109 seconds (Bandar Balilah, 87) | 19 of 19 ayahs, in less than 6 seconds |
| MP3 of 51 minutes (Hizb 57, recited twice) | All 10 pages and 4 rub', twice, in about 1 minute |
| Cuts of the first 3 pages of the 51 minutes | In the same second as the published times |
| Most memory used by the app | 435 MB |
| Temporary file after the split | Deleted |
| Mushaf | Opens at the first ayah of the segment, and stays there after Next and -5s |

A real phone is slower than this PC, so it will need more time.

**A bug found there and corrected:** when a segment started again, the mushaf scrolled up to the
ayah before it.

**Size of the app.** The speech model and FFmpeg need large libraries:

| | v4.7 | v4.8 |
|---|---|---|
| Android | 60 MB | 103 MB (215 MB before the libraries were compressed) |
| iPhone | 10 MB | 44 MB |

About 30 MB of the Android app is only for emulators such as BlueStacks. Without it, the app
does not run there.

GitHub builds both the Android and the iPhone app. **The iPhone app was never opened:** there
was no iPhone or Mac to test it.

**For you to test:**

- [ ] On your phone: a downloaded surah, an imported MP3 and a YouTube recitation, by page, rub',
      nisf, hizb and juz.
- [ ] A recording made with a phone. This is the weakest case, see phase 1.
- [ ] A 1-hour recording: the time, the battery and the heat.
- [ ] Screen off, and a phone call, during the analysis.
- [ ] An older or cheaper phone, and an iPhone.

**Before the next release: a permanent signing key.** GitHub signs every release with a new key,
so Android refuses to update the app. It must be uninstalled first, and that deletes the
library and the segments.

## v4.9: Download now, and the mushaf of the whole audio

All 169 tests pass, 20 of them new. They download from a small server on the PC and use a simulated
player: stopped and continued downloads, no internet, two recitations of one reciter, both already
in the library, jumps in the mushaf, the next audio, Arabic and small phones.

The app itself, on an Android 17 emulator with internet, with suwar of Maher Al Muaiqly:

| Test | Result |
|---|---|
| Split on Al-A'la, used online | The message has the button Download now |
| Download now, while it plays | Downloaded in a few seconds. In the library once, without the button |
| Split of the downloaded surah, in airplane mode | 19 of 19 ayahs, 2 pages |
| The book on the main screen, before the split | Grey, and a tap says what to do |
| The book after the split, while it plays | Opens at the ayah that is recited, and the audio goes on |
| 45 seconds of playing, and a jump to 1:56 | The green ayah follows, and stays on the screen |
| Download now in the library, in airplane mode | Fails, and the button can be pressed again |
| The same button with internet | Downloaded, and the button disappears |
| Memory used by the app | 164 MB |

**Also seen, not from this version:** the notification plugin writes an error in the log of Android
when a notification is closed ("Missing type parameter"). Nothing stopped working because of it.

**For you to test on your phone:** a long surah with slow internet, and the mushaf of a 1-hour audio.

## After v4.9: the segments window, the swipes and the new Warsh font

All 192 tests pass, 23 of them new. They pull and let go slowly and quickly, in both directions, in
English and in Arabic, and check that sliders and lists keep their own movements.

The app itself, on an Android 17 emulator:

| Test | Result |
|---|---|
| The line of the segments, or an empty spot, pulled up and down | The window follows the finger, and goes to the nearest end |
| Search in the window, then the back button | Finds the segment. Only the window closes, not the app |
| Swipe from left to right on the main page | The library comes in. On the sliders, only the slider moves |
| A segment pulled down from the middle | The main page is seen behind it, and comes back. The audio goes on |
| The same, for a segment opened from the window | Comes back to the window |
| Pulled down on the mushaf | The mushaf scrolls. On the title, the page leaves |
| Settings, YouTube, Quran and surahs, swipe to the right | They leave, one page at a time. A short, slow swipe does nothing |
| Arabic | The same, from right to left |
| The line of the library from the bottom | Follows the finger, to the full screen or closed |
| Split and mushaf in Warsh, with the new font | All letters are there, and the green ayah is readable |
| Memory used by the app | 125 MB |

**For you to test on your phone:** how the swipes feel, on Android and on an iPhone.
