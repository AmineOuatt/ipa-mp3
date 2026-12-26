# Plan

| Step | Status |
|------|--------|
| 1. Clean up and test the app | Done, see [CLEANUP.md](CLEANUP.md) |
| 2. Fix the bugs found during the cleaning | Done |
| 3. Finish the player controls in the notification | Written, needs a check on your phone |
| 4. Check that the app does not close by itself | To do, needs your phone |

## 2. Fix the bugs found during the cleaning

They were in the app before the cleaning. Except where noted, each one has a test
that failed before the fix.

Player:

- [x] **Stop froze the app.** The Stop button of the notification called itself
      without end.
- [x] **"Next segment" jumped back.** The main screen still repeated the first
      segment behind the segment player. Turning the loop off there had no effect
      either, and neither had new limits for a segment. Both screens now share one
      loop button.
- [x] **The audio started by itself after a phone call**, even when it was paused
      before the call. The test cannot simulate a real call.
- [x] **Trying out a surah disturbed the open audio.** The surah jumped back at the
      end of the loop of the open audio, and then the main screen played the surah
      under the name of the other audio. The try-out now stops when its screen
      closes.

Library:

- [x] **Downloading a folder again erased segments**, and the names that the user
      had given. It also made a second group with the same name.

Downloads:

- [x] **A folder could forget its downloads.** Two downloads that ended together
      wrote `.playlist.json` at the same time.
- [x] **Stopping a YouTube download did not start the next one**, and stopping it
      early made it try again in the background.
- [x] **A lost connection threw away what a surah had already received.** The next
      try now continues from there.
- [x] **"View queue" did nothing** after downloading a whole folder. This one was
      fixed in step 5 of the cleaning, when the three dialogs became one.
- [x] **Messages with "View queue" never left the screen.**
- [x] **The list of reciters loaded without end** when the site had a problem. It
      now says so, with a button to try again.

## 3. Finish the player controls in the notification

The notification has previous, -5 seconds, pause, +5 seconds, next and stop, on
Android and iPhone.

- [x] Show the name of the segment that is being repeated, under the name of the
      audio.
- [ ] Check every button on a real phone, with the screen locked.
- [ ] Repeat a segment that ends at the very end of an audio. It must go back to
      the start of the segment, not to the start of the audio.
- [ ] Pause, receive a call, and hang up. The audio must stay paused. Then do the
      same while it plays: it must continue after the call.

Done when all of this works on a real phone with the screen locked.

## 4. Check that the app does not close by itself

You saw the app close after about 15 minutes on your Android phone. Version 4.0
added the background playback service that Android asks for, which was the likely
cause. It still has to be confirmed.

- [ ] Play for at least one hour with the screen off.
- [ ] If it closes, read the reason that Android recorded, with the phone
      connected by USB: `adb shell dumpsys activity exit-info com.example.mp3`
- [ ] Watch the memory during that hour, to rule out a leak.
- [ ] Repeat with battery saving on, because some phones close apps more
      aggressively.

Done when it plays for one hour with the screen off, on your phone.

## To decide

These are not clear bugs, so nothing was changed. Say which ones you want. The
first two are the most important, because they can lose your audios or segments.

- **The app has no signing key of its own.** GitHub signs each release with a
  temporary key, so Android will probably refuse to install a new version over the
  old one. Uninstalling the old one would delete the library and the downloads.
  The app needs a key that stays the same, kept in the secrets of GitHub.
- **Imported files can disappear on Android.** The app plays a copy that is in the
  temporary storage of the phone, and the phone may empty it when space runs out.
  The segments would stay, but not the sound. Downloads are not concerned. The app
  could keep its own copy instead, which uses more space.
- **Arabic.** Most screens stay in English when the app is in Arabic. 33
  translations are written but not used.
- **The waveform is drawn at random.** It does not show the real sound.
- **"Open Battery Settings"** only shows a message. It does not open the settings.
- **A stopped YouTube download starts over** when it is resumed. Surahs continue
  from where they were.
- **The contact in About** is a made-up address, `amine.dev@example.com`.
- **An update may lose the files on iPhone.** The library remembers the full
  address of each file, and iPhones can move the folder of an app when it is
  updated. This has not been checked on a phone.
