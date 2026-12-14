# Changelog

## 0.6.0

- Your path. KoboDo now steps aside as you need it less, going through four stages: Learning, Steady, Light touch, Free. It suggests a longer session first, then asks only every third session, and at the end tells you that you don't need it any more. If the phone comes back, it asks every time again. Statistics show where you are and what the next stage takes.
- "Let me go": turns off start at login, quits, and shows the app in Finder.
- Focus stars. After the phone question, rate your focus from 1 to 5. Statistics show it as a percentage, also compared with the week before, and per mode. The CSV export has a new `focus_quality` column.
- One sentence about your week at the top of Statistics.
- The first launch explains why KoboDo blocks nothing.
- English is now the default language. Italian is in Settings.
- The tab bar shows only the selected label, so no language gets cramped.
- The sound is on by default, and also plays when a break ends.
- Uninstall instructions in the README, and what happens to your data.

## 0.5.1

- Break lengths are adjustable in Settings → Session, from 1 to 60 minutes for each mode, with a button to go back to the defaults. Settings also say where the defaults come from.

## 0.5.0

- Breaks. After each session KoboDo suggests a break that fits it: 5 minutes after Short, 17 after Medium, 20 after Long. Start it or skip it. The break has its own timer and menu bar icon, and survives restarts like a session. You can turn breaks off in Settings.
- The panel opens by itself when a session or a break ends, without taking your keyboard. You can turn this off with "Open the panel at the end".
- Statistics show how many breaks you took. The CSV export has a new `took_break` column.
- The weekly focus comparison is written in hours and minutes.
- A curated README with images, in English and Italian. `--snapshot` now uses sample data and never touches your own.

## 0.4.0

- New panel built on AppKit instead of the system menu bar window. Corners are clean now, and there is no more transparency hack.
- Real Liquid Glass window on macOS 26 and later, with a stronger glass rim on controls. You can turn this off with "Glass window".
- Glass tab bar with a sliding selection.
- Time-left indicator during a session: ring, fill or bar, chosen in Settings.
- Hand-drawn menu bar icon. The stone sits above the basin, rests in it during a session, and gets a dot when the session is over.
- Sessions are saved to disk and survive quitting, crashes, restarts and sleep. A session now ends at the exact second.
- Optional Focus mode through Shortcuts, run when a session starts and when it ends.
- Optional global keyboard shortcut, which you can change.
- Trackpad feedback when the stone reaches the basin.
- Statistics: the last 7 days compared with the 7 before. Also export to CSV, plus backup and restore.
- A visible warning when a `themes.json` has an error.
- English and Italian interface. The README is now in English, with an Italian version.

## 0.3.3

- Clearer work screen. End a session early by holding the ring for two seconds.

## 0.3.2

- The stone is moved with an AppKit surface, so dragging works reliably.
- Version number and an update check inside the app.

## 0.3.1

- Draggable stone, rounded window, "System" theme, minutes in the menu bar.

## 0.3.0

- Glass, transitions, app icon, start at login, first-run screen.

## 0.2.0

- Themes in JSON, statistics, the stone ritual, personal-use license.

## 0.1.0

- First menu bar app, build script and DMG.
