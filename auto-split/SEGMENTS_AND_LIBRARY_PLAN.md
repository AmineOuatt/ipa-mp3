# Plan: the segments window and the swipe to the library

Branch: `feature/auto-split`. Steps 1 and 2 change the same page, so they are one commit. The owner approved this design:

![The segments window and the swipe to the library](segments-library-design.png)

| Step | Status |
|---|---|
| 1. The segments window | Done |
| 2. The swipe to the library | Done |
| 3. All tests, and the app on an emulator | To do |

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

## Step 3. Tests

Pull and let go in both directions, slow and fast. Search, filter, back button, rename and delete in
the window. Swipe on each slider: only the slider moves. Arabic, small phones, large text. All the
older tests. Then the app itself on an emulator.
