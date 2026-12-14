# KoboDo

*[Leggi in italiano](README.it.md)*

A macOS menu bar app that helps you **learn to put your phone down** while you study or work. It doesn't block anything.
The guiding idea: an object that works to make itself unnecessary.

## How it works

- **Start.** Pick a length (Short 25 min, Medium 52, Long 90), put your phone away, then drag the stone into the basin.
- **During.** Open the panel to see how much time is left, as a closing ring, a rising fill or a bar (you choose in Settings). The menu bar icon shows the stone resting in the basin. If you like, it can also show the minutes left (`24:00`).
- **Ending early.** Only on purpose: hold the button for two seconds. No penalty.
- **End.** A dot appears on the menu bar icon. One factual question: *did you touch your phone?* Yes or no.
- **Statistics.** Only outside sessions, and only things actually measured:
  - The last 7 days compared with the 7 before.
  - Phone-free sessions.
  - Focus per day, month and in total.
  - Average and longest session.
  - Results per length.
  - Your best time of day.
  - How long it takes you to start (goal: under 2 minutes).
  - If you turn it on, how many times you switched apps.
  - No streaks to defend.

Sessions survive quitting, crashes, restarts and sleep. If a session ended while KoboDo wasn't running, the question waits for you.

## Features

- A Liquid Glass panel on macOS 26 and later (a translucent material on earlier versions), with themes in a single JSON file.
- Optional **Focus mode** through Shortcuts: KoboDo runs a shortcut you choose when a session starts and when it ends.
- Optional **global keyboard shortcut** to open the panel. The default is ⌥⌘K and you can change it.
- **Trackpad feedback** when the stone reaches the basin (Force Touch trackpads).
- **Export** to CSV, and **back up and restore** your data as JSON.
- **English and Italian.** By default it follows your system language, and you can switch in Settings.
- Starts at login if you want it to.

## Install

1. Download the latest `KoboDo-x.y.z.dmg` from [Releases](https://github.com/tombino104/KoboDo/releases).
2. Open it and drag KoboDo into Applications.
3. The app is signed ad-hoc and is not notarized, so the first time macOS says *"KoboDo can't be opened"*. To get past it:
   1. Open **System Settings → Privacy & Security**.
   2. Scroll to Security and click **Open Anyway**.

   Or run this from Terminal:

   ```bash
   xattr -dr com.apple.quarantine /Applications/KoboDo.app
   ```

Requires macOS 14 or later.

## Update

In **Settings**, press **Check for updates** (KoboDo only checks when you ask). If a newer version exists, the button turns into **Download x.y.z** and opens the release page. Quit KoboDo, then drag the new version into Applications to replace the old one. Your data stays where it is.

## Focus mode with Shortcuts

macOS has no public API to switch Focus on and off, so KoboDo uses Shortcuts.

1. Open the Shortcuts app and create two shortcuts:
   - **KoboDo start**, with the action *Set Focus → Do Not Disturb → On*.
   - **KoboDo end**, with *Set Focus → Do Not Disturb → Off*.
2. In KoboDo, go to **Settings → Focus mode**, turn on **Use Shortcuts** and pick the two shortcuts.

Any shortcut works: you can also use it to dim the screen, start a playlist, and so on.

## Your data

Everything stays on your Mac, in `~/Library/Application Support/KoboDo/`:

| File | What it holds |
|---|---|
| `sessions.json` | Finished sessions |
| `active.json` | The session in progress, if there is one |
| `themes.json` | Optional. Your own themes |

## Themes

All themes live in [`Resources/themes.json`](Resources/themes.json): paper, session colors, glass, the title font and how transparent the window is. No color is hard-coded.

To add your own:

1. Put a `themes.json` in `~/Library/Application Support/KoboDo/`. Entries with the same `id` replace the built-in ones.
2. Press **Reload themes** in Settings.

If the file has a mistake, Settings shows where it is.

## Build from source (no Xcode needed)

The Command Line Tools are enough (`xcode-select --install`).

```bash
./scripts/build-app.sh      # builds build/KoboDo.app
./scripts/make-dmg.sh       # builds the DMG
open build/KoboDo.app
```

Without full Xcode, SwiftUI macros (`@State` and others) are not available. The code uses `ObservableObject` and `@Published` instead.

`build/KoboDo.app/Contents/MacOS/KoboDo --snapshot <folder>` saves PNGs of the main screens, for checking layout. ImageRenderer does not draw glass, so it is missing from those images.

## Releases

Push a `vX.Y.Z` tag and GitHub Actions builds a universal DMG and attaches it to the release. See [CHANGELOG.md](CHANGELOG.md).

## License

Personal, non-commercial use only. See [LICENSE](LICENSE). The source is readable, but this is not an open source license.
