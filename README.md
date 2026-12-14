<h1 align="center">KoboDo</h1>

<p align="center">
  <b>The useless app.</b><br>
  A macOS menu bar app that helps you study without your phone. It blocks nothing, rewards nothing, and works until you don't need it any more.
</p>

<p align="center">
  <a href="https://github.com/tombino104/KoboDo/releases/latest"><b>Download</b></a> ·
  <a href="https://kobodo.odoo.com/">Website</a> ·
  <a href="#install">Install</a> ·
  <a href="CHANGELOG.md">What's new</a> ·
  <a href="README.it.md">Italiano</a>
</p>

<p align="center"><img src="docs/images/English/hero.jpg" alt="KoboDo: the start screen, a session in progress, and the statistics, under the menu bar" width="100%"></p>

## How a session goes

**1 · Start.** Pick a length, put your phone away, and drag the stone into the basin. The gesture is the promise.

| | Session | Break after |
|---|---|---|
| Short | 25 min | 5 min |
| Medium | 52 min | 17 min |
| Long | 90 min | 20 min |

These are starting points, not rules: Pomodoro (25+5), DeskTime's data (52+17) and roughly 90-minute cycles. Change any break, from 1 to 60 minutes, in **Settings → Session**.

**2 · During.** The panel stays out of the way. Open it to see the time left, drawn the way you prefer: a closing ring, a rising fill or a bar. To end early, hold the button for two seconds. There is no penalty.

<p align="center"><img src="docs/images/English/indicators.jpg" alt="The three time-left indicators: ring, fill and bar" width="100%"></p>

**3 · End, and a break.** When time is up, the panel opens by itself, without taking your keyboard. One factual question: *did you touch your phone?* Then one to five stars for how good your focus really was. Not how you wish it went. Then KoboDo suggests a break of the length you set for that session. Start it or skip it. When the break is over, the panel opens again so you know.

<p align="center"><img src="docs/images/English/ending.jpg" alt="End of a session: the phone question, the focus stars, the break offer" width="100%"></p>

If you'd rather nothing opened by itself, turn off **Open the panel at the end** in Settings. The menu bar icon still tells you where you are:

<p align="center"><img src="docs/images/English/menubar.png" alt="Menu bar icon states: ready, in a session, done, on a break" width="80%"></p>

## It works to become useless

KoboDo watches only your honest answers, and steps aside as you need it less.

| Stage | When | What changes |
|---|---|---|
| Learning | From the start | KoboDo asks after every session. |
| Steady | 8 of your last 10 sessions phone-free | It suggests a longer default session. |
| Light touch | 18 of your last 20 | If you agree, it asks only every third session. |
| Free | 27 of your last 30, over three weeks or more, with good focus | It tells you that you don't need it any more. Keep it quietly, or let it go. |

If the phone comes back, KoboDo goes back to asking every time. There is nothing to lose and nothing to defend. Letting it go turns off start at login, quits, and shows the app in Finder so you can drag it to the Trash.

<p align="center"><img src="docs/images/English/path.jpg" alt="Why KoboDo blocks nothing, the light touch stage, and the moment it lets you go" width="100%"></p>

## Statistics, without streaks

Only outside sessions, and only things that were actually measured. There are no streaks to defend.

- One sentence about your week, with the most notable change, before any number.
- The last 7 days compared with the 7 before: focus, sessions, phone-free rate, focus quality.
- Focus quality: the average of your stars, as a percentage.
- Where you are on your path, and what the next stage takes.
- Phone-free sessions, and how many breaks you actually took.
- Focus per day, per month and in total; your average and longest session.
- Results per length, and your best time of day.
- How long it takes you to start (the goal is under 2 minutes).
- If you turn it on, how many times you switched apps.

<p align="center"><img src="docs/images/English/stats-settings.jpg" alt="The statistics and the settings" width="72%"></p>

## Themes

Paper, Sage and Night, or **System**, which follows light and dark mode. Every color lives in one JSON file, and you can add your own.

<p align="center"><img src="docs/images/English/themes.jpg" alt="The Paper, Sage and Night themes" width="100%"></p>

## Everything else

- **Liquid Glass** on macOS 26 and later, with a translucent material on earlier versions.
- **Sessions survive** quitting, crashes, restarts and sleep. If a session ended while KoboDo was closed, the question waits for you.
- **Focus mode** through Shortcuts, if you want it: KoboDo runs a shortcut you choose when a session starts and when it ends.
- **A global keyboard shortcut** to open the panel, off by default. It is ⌥⌘K and you can change it.
- **Trackpad feedback** when the stone reaches the basin.
- **Export** to CSV, and **back up and restore** as JSON. Nothing leaves your Mac.
- **English by default**, with Italian one click away in Settings. Or let it follow your system.
- **Starts at login**, if you want it to.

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

## Uninstall, and your data

Drag KoboDo from Applications to the Trash. Your sessions and settings stay on your Mac, so if you install it again, everything is where you left it.

To remove everything:
1. In KoboDo, **Settings → Data → Erase all statistics**. Or delete the folder `~/Library/Application Support/KoboDo/`.
2. Optionally, delete `~/Library/Preferences/org.kobodo.app.plist` to reset the settings.

Some uninstaller apps (such as AppCleaner) delete these files for you. Then nothing is kept.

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

`build/KoboDo.app/Contents/MacOS/KoboDo --snapshot <folder>` renders the README images, in English and Italian. It uses sample data and a separate preferences domain, so your own sessions and settings are never touched. ImageRenderer cannot draw real glass, so in those images it is imitated.

## Releases

Push a `vX.Y.Z` tag and GitHub Actions builds a universal DMG and attaches it to the release. See [CHANGELOG.md](CHANGELOG.md).

## License

Personal, non-commercial use only. See [LICENSE](LICENSE). The source is readable, but this is not an open source license.
