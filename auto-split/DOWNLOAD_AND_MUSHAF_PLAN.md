# Plan for v4.9: download an online audio, and the mushaf of a whole audio

Branch: `feature/auto-split`. One commit for each step. The release comes last, and only if all the
tests pass.

| Step | Status |
|---|---|
| 1. An online audio becomes the downloaded one | Done |
| 2. The button "Download now" | Done |
| 3. The mushaf of the whole audio | Done |
| 4. All tests, then release v4.9 | Done, see the end of `RESULTS.md` |

## What the owner wants

1. An audio that is used from the internet cannot be split. The message that says so gets a button,
   **Download now**, that downloads exactly this recitation.
2. The library has the same button on each audio that is not downloaded.
3. The library never shows the same recitation twice, once online and once downloaded. The online
   one **becomes** the downloaded one.
4. The main page gets a button for the **mushaf of the whole audio**, in the box with Set Start,
   Reset, Set End and the play buttons.

## Step 1. An online audio becomes the downloaded one

- When a download ends, the library looks for the audio with the same address. It keeps its name,
  segments, group and place, and from then on it plays from the file.
- This also counts for a download from the Quran browser, and for the folder of a whole reciter.
- **Exactly this recitation.** Some reciters have several, such as Hafs and Warsh, or murattal
  and mujawwad. The app gave all of them the same file name. A download from the library has
  its own file name, with the address in it.
- If the same recitation is already on the phone, it is not downloaded again. The size of the file
  shows if it is the same.
- If the library has both already, they become one, with the segments of both.
- If this audio is open, it goes on at the same second, from the file.

Tests: name, segments and group stay; no second entry; two recitations of one reciter; already on
the phone; both in the library; stopped and continued; no internet, then again.

## Step 2. The button "Download now"

- **Split on an online audio:** a window with the message, Cancel and Download now. While it is being
  downloaded, Split says so. When it is done, a message says that it can be split.
- **Library:** a download button on each online audio. It becomes a circle that fills up, and
  disappears when the audio is on the phone. If the download failed or was stopped, the button
  starts it again.

Tests: both buttons, the circle, the end while the library is open, English and Arabic, a small
phone.

## Step 3. The mushaf of the whole audio

- A book button at the end of the row with the play buttons.
- It opens the mushaf at the ayah that is recited now. The audio goes on, nothing starts again.
- The whole recitation is white, and the green ayah follows it, as in the segment player.
- Under it: the name, the progress and the same play buttons as on the main page.
- If the audio was never split, the book is grey, and a tap says what to do.
- The segment player and this page share one mushaf widget, so both stay the same.

Tests: opens at the current ayah, follows, jumps, next audio, never split, Arabic, a small phone.
The segment player still passes all its own tests.

## Step 4. Tests and release

1. Format, analysis and all the tests.
2. The app on an emulator: download a short surah from the library, split it, open its mushaf.
3. Results in `RESULTS.md`, version 4.9.0, text of the release.
4. Push the branch, wait until GitHub has built it, then the tag `v4.9`.
5. Download both files of the release and check them.
