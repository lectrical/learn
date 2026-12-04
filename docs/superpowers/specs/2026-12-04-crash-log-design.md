# Crash log — design (short)

## Why

When something goes wrong in the app on the phone, nobody finds out: nothing catches
errors the code doesn't handle, so they are lost. The owner wants to see them, so bugs
get fixed instead of piling up as the app grows.

## Goals

- Every error the app doesn't handle is recorded on the device, on Android and Windows,
  learner screens and the Author area alike.
- The owner can read the log, share it (phone share menu) and clear it.

## Non-goals

- No crash-reporting service. Nothing leaves the device unless the owner shares it.
- No change to errors the app already handles (they already show a message).

## Anti-goals

- A token, or anything secret, ever written to the log.
- A pop-up interrupting a learner (above all in a mock test).
- An error that repeats many times a second filling the log or slowing the app.

## Approaches

1. **A log file on the device, shown in Settings** (chosen). Simple, private, works offline.
2. A crash-reporting service: sends reports automatically, but sends data off the device
   and adds a third-party package. Ruled out by the anti-goals.
3. Adding crashes to "Reported problems": that list is for notes about a question
   (wrong answer and so on); mixing the two would muddle both.

## Design

- **Catching.** Errors from Flutter (`FlutterError.onError`) and from everything else
  (`PlatformDispatcher.instance.onError`) are recorded. Flutter's own handling still runs
  as before (the message in the console while developing).
- **An entry** holds: the time, the error message, where in the code it happened (the
  stack trace, cut to a sensible length), the screen the learner was on, and the device
  type. Every entry passes through `redactSecrets` before it is written.
- **Limits.** The last 50 entries are kept. The same error again within a minute adds to
  its count instead of a new entry.
- **Where.** A file in the app's support folder. The code lives in `lib/core/`, so any
  future module is covered.
- **Noticing.** Nothing pops up. The Settings tile reads "Error log", with a count of new
  entries ("2 new") until the log is opened.
- **The Error log screen** (in Settings, next to "Reported problems"): newest first, each
  showing the time and the message; tap one for the full details. **Share** sends the log
  as a text file through the share menu; **Clear** empties it after a confirmation.
  Empty: "No errors recorded."
- **Tests:** an error is recorded; a token in an error is removed; never more than 50;
  repeats grouped with a count; the screen in `accessibility_test.dart`.

## Left to the builder

The exact cut-off for long stack traces, the file name and format, and how the
"new" count is remembered.
