<div align="center">

<img src="docs/hero.gif" width="400" alt="The JerryUsageBar popover: Jerry, a small green fuel can, drags himself along while a snail overtakes him. Below, the session limit shows 92% used. A smaller snail on the bar marks the time, and a line says: You're outrunning the snail. At this pace, empty in about 20m.">

# JerryUsageBar

**This is Jerry. He runs on your Claude Code limits.**<br>
A tiny Mac menu bar app that shows how much of your limits you have used, and a fuel can who takes it personally.

[**Download for Mac**](../../releases) · macOS 14 or newer · free and open source

</div>

## Meet Jerry

He lives at the top of the popover, and his day depends on yours. The higher of your two limits decides his mood.

| | |
|---|---|
| <img src="docs/calm.gif" width="400" alt="Jerry skates calmly through the night"> | **Under 50%.** Plenty of fuel. Life is good. |
| <img src="docs/busy.gif" width="400" alt="Jerry races downhill on his skateboard and flies off a ramp"> | **50 to 89%.** Everything is under control. Probably. |
| <img src="docs/empty.gif" width="400" alt="An exhausted Jerry is overtaken by a snail"> | **90% or more.** Overtaken by a snail. |
| <img src="docs/refueled.gif" width="400" alt="Jerry dances under a disco ball with pine trees as backup dancers"> | **Limit reset.** Disco. The smallest tree is always late. |
| <img src="docs/asleep.gif" width="400" alt="Jerry sleeps under a pine tree and snow lands on his head"> | **No data yet.** Do not wake him up. |

The animation runs only while the popover is open, and it respects Reduce Motion.

## Race the snail

A small snail crawls along each bar. **The snail is the clock, the bar is you.**

- **Snail ahead?** At this pace you make it to the reset.
- **You're far ahead?** Jerry warns you: *"You're outrunning the snail. At this pace, empty in about 40m."*

It is a guess, based on your average pace since the last reset. Take a break, and the snail catches up.

## No login. No network. No cookies.

- **It never touches your Claude login.** Claude Code already sends your limits to its status line. Jerry just reads them.
- **It has no network permission.** The app runs in the macOS App Sandbox and cannot go online.
- **It can open only two places in your home folder**, besides its own private storage:
  - `~/.claude/settings.json`, to add or remove its one `statusLine` entry
  - `~/Library/Application Support/JerryUsageBar/`, for the script, the usage data and backups of your settings.

If you keep API keys in `settings.json`, they are in a file that the app reads and backs up. They stay on your Mac, and only your user account can read the backup.

## Install

You need a Claude subscription and Claude Code.

1. Download the DMG from [Releases](../../releases) and drag JerryUsageBar to Applications.
2. Open it. macOS blocks it the first time: close the warning, go to **System Settings > Privacy & Security** and click **Open Anyway**.
3. Click **Jerry** in the menu bar, then **Install**. You see exactly what will change before anything does. Click **Install** again to confirm.
4. Send a message in Claude Code. Your numbers appear after the first answer.

**Settings** are behind the small Jerry in the corner of the popover. Choose what the menu bar shows: the limit closest to running out, the session, the week or only Jerry. **Open at login** is there too, off by default.

**Why "Open Anyway"?** The app is not notarized by Apple, because that needs a paid developer account. You can check the download against the SHA-256 in the release notes, or build it yourself.

Already have a status line? It keeps working. Jerry passes it the same data and shows its output.

## No numbers?

Jerry only knows what Claude Code tells its status line. If he keeps sleeping:

- **Send a message first.** Claude Code sends the limits after its first answer.
- **Trust the folder.** Until you accept Claude Code's trust question for a folder, its status line stays blank.
- **Check your plan.** The limits come only with Claude Pro, Max or Ultra, not with an API key.
- **Look for another status line.** A project can have its own in `.claude/settings.json`, and that one wins there.
- **Look for `disableAllHooks`.** It turns the status line off too.

<details>
<summary><b>Uninstall</b></summary>

1. Click the app in the menu bar, click the small Jerry in the corner, then **Uninstall…**. This removes the `statusLine` entry, or puts your earlier one back, and turns off **Open at login**. Your other settings stay as they are.
2. Click **Quit** and move JerryUsageBar to the Trash.
3. To remove its data too, delete these folders. The first one contains the backup of your settings.
   - `~/Library/Application Support/JerryUsageBar`
   - `~/Library/Containers/com.stana.JerryUsageBar`

Do step 1 first. If you only delete the app, the entry stays in your Claude Code settings.

</details>

<details>
<summary><b>How it works</b></summary>

Claude Code can run a small status line script and send it information about your session, including your limits.

1. The app installs such a script, after asking you.
2. The script saves what Claude Code sends in `usage.json` on your Mac. That is everything a status line gets, not only the limits, and only your user account can read the file.
3. The app takes only the limits from that file, and Jerry reacts.

</details>

<details>
<summary><b>Build from source</b></summary>

Built with Xcode 27.2; older versions are not tested. No developer account needed.

```sh
xcodebuild -project JerryUsageBar.xcodeproj -scheme JerryUsageBar -configuration Release -derivedDataPath .build/release build
open .build/release/Build/Products/Release/JerryUsageBar.app
```

Tests:

```sh
xcodebuild test -project JerryUsageBar.xcodeproj -scheme JerryUsageBarTests -destination 'platform=macOS' -derivedDataPath .build/tests
```

</details>

<details>
<summary><b>Known limitations</b></summary>

- The numbers update only while Claude Code is in use. Usage elsewhere, such as on claude.ai, shows up the next time Claude Code reports your limits.
- After a reset, that limit shows "–" until new numbers arrive. The app does not guess them.
- With several sessions open, the last one to report wins, so older numbers can appear for a moment.
- If `~/.claude/settings.json` is a link to another file or not valid JSON, the app does not change it and tells you why.
- Settings in a folder other than `~/.claude` are not supported.
- Tested only on macOS 27 with Apple silicon. Built for Intel and macOS 14 too, but not tested there.

</details>

---

<div align="center">

Got an idea for what Jerry should do next? [Open an issue](../../issues).<br>
If he made you smile, a ⭐ keeps his tank full.

[MIT license](LICENSE) · Not affiliated with Anthropic

</div>
