# Plan: the segments window and the swipe to the library

Branch: `feature/auto-split`. Steps 1 and 2 change the same page, so they are one commit. The owner approved this design:

![The segments window and the swipe to the library](segments-library-design.png)

| Step | Status |
|---|---|
| 1. The segments window | Done |
| 2. The swipe to the library | Done |
| 3. Every page is left with a swipe | Done |
| 4. All tests, and the app on an emulator | Done. See [RESULTS.md](RESULTS.md) |

## Step 1. The segments window

- A line above "Saved Segments". Hold it and pull it up: the segments fill the whole screen, with a
  search bar and the filter. A tap on the line does the same.
- It follows the finger. When it is let go, it goes to the nearest end.
- The line pulled down, or the back button, brings the main page back and empties the search.
- The search button of the main page opens the window, ready to type. Before, the keyboard left no
  room for the segments.
- The player goes on. A segment that is opened from the window comes back to the window.

## Step 2. The swipe to the library

- A swipe from left to right, anywhere on the main page, brings the library in from the left, at full
  height. In Arabic it is from right to left, because the page is mirrored.
- Not on the sliders, which need this movement themselves.
- It closes with a swipe back, a tap beside it, the back button, or when an audio is chosen.
- The button with three lines opens the library from the bottom, as before. Both show the same.

## Step 3. Every page is left with a swipe

- A segment, and the mushaf of the whole audio, come from below. A swipe down on the cover, the title
  or an empty spot brings the main page back. On the mushaf itself, the finger scrolls the text.
- The other pages (Quran, surahs, YouTube, settings, about) come from the side. A swipe from left to
  right leaves them. In Arabic it is from right to left.
- The page follows the finger, and the page before is seen behind it. It leaves after about a third of
  the screen, or with a short and quick swipe. Otherwise it comes back.
- The segments window is held anywhere, not only by its line. A long list scrolls first, and pulls the
  window down from its top.
- The line of the library from the bottom follows the finger too.
- This is one setting of the theme, so a new page has it without more work.

## Step 4. Tests

Pull and let go in both directions, slow and fast. Search, filter, back button, rename and delete in
the window. Swipe on each slider: only the slider moves. Arabic, small phones, large text. All the
older tests. Then the app itself on an emulator.
