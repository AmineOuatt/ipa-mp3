# Plan 2: four fixes

Branch: `cleanup-from-v4.5`. One commit for each fix.

- [x] **1. The green download message stays on the screen**
- [x] **2. Android: no player in the notifications**
- [x] **3. Android: the app closes itself after 10 to 15 minutes**
- [x] **4. Android: the audio goes on when the app is removed**

## 1. The green download message stays on the screen

**Problem.** After pressing download, a big green message appears at the bottom
and stays there until it is pressed.

**Cause.** The message has a "VIEW QUEUE" button, and Flutter keeps messages
with a button on the screen until they are closed.

**Fix.** A smaller message, on one line, that goes away after 2 seconds. When
several downloads are started in a row, only the last message is shown.

## 2. Android: no player in the notifications

**Problem.** On iPhone the player can be controlled from the lock screen. On
Android there is nothing in the notifications.

**Cause.** The icons of the notification are only named in the Dart code. The
release build takes them for unused and removes them. Without them Android
refuses everything the player sends: `You must specify an icon resource id to
build a CustomAction`. This does not happen in debug builds. Checked with the
published v4.5 APK on an emulator with Android 17.

**Fix.** Keep the icons in the release build. The notification has back
5 seconds, pause / play and forward 5 seconds, and also previous and next.

## 3. Android: the app closes itself after 10 to 15 minutes

**Problem.** The app closes itself while it plays in the background.

**Cause.** The same missing icons. The background service of the player starts
together with its notification, so it never started. Android took the app for
an unused one, which it may mute, freeze or close at any time. On the emulator
it was frozen about a minute after the screen was turned off.

Two more things could close the app:

- Stop, in the notification or by swiping it away, made the player and the
  screen stop each other without end, and the app froze.
- Some phones (Samsung, Xiaomi) close apps in the background to save battery.
  The button "Open Battery Settings" only showed a message.

**Fix.**

- Fix 2 makes the service start.
- Stop only stops once.
- The button in the settings asks Android to leave the app running.

## 4. Android: the audio goes on when the app is removed

**Wanted.** Leaving the app keeps the audio playing. Removing the app from the
recent apps stops it.

**Fix.** Leaving the app needs the service of fix 2. When the app is removed,
the player stops, and its notification goes away.
