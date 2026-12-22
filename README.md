# JerryUsageBar

<img src="docs/hero.png" width="400" alt="The JerryUsageBar popover with a bar for the current session, a bar for the current week, and Jerry, a small green fuel can">

A Mac menu bar app that shows how much of your Claude Code session (5-hour) and weekly (7-day) limits you have used.

**No login, no network, never touches your Claude login.**

Not affiliated with Anthropic. The numbers in the picture are made up.

## What you need

- macOS 14 or newer
- Claude Code with a Claude subscription

## How it works

Claude Code can run a small "status line" script and send it information about your current session, including your usage limits.

1. JerryUsageBar installs such a script, after asking you.
2. While you use Claude Code, the script saves the latest information in a file on your Mac, `usage.json`. It saves everything Claude Code sends to a status line, not only the limits, and only your user account can read the file.
3. The app takes only the usage limits from that file and shows them.

If you already have a status line, it keeps working: the script passes it the same data and shows its output. Otherwise you see `⛽ Jerry` in Claude Code.

### What the app can reach

The app runs in the macOS App Sandbox. It has no network permission, and besides its own private storage it can open only these two places in your home folder:

- `~/.claude/settings.json`, to add or remove the `statusLine` entry
- `~/Library/Application Support/JerryUsageBar/`, for the script, the saved usage data and a backup of your settings

It cannot open the rest of `~/.claude`, and it never asks for your Claude login.

**Good to know:** if you keep secrets such as API keys inside `settings.json`, they are in a file that the app reads to change that one entry. They stay on your Mac. The backup is a full copy of the file, and only your user account can read it.

## Install

1. Download `JerryUsageBar-0.1.0.dmg` from the [Releases](../../releases) page.
2. Open it and drag JerryUsageBar to Applications.
3. Open the app. The first time, macOS will block it: see "Open Anyway" below.
4. Click the app in the menu bar (it shows "–"), then click **Install**. You see exactly what will change before anything does.
5. Send a message in Claude Code. Your numbers appear after the first answer.

Click Jerry to choose between the percentage and a small Jerry in the menu bar.

### Open Anyway

The app is not notarized by Apple, because that needs a paid developer account. So macOS warns you the first time:

1. Open JerryUsageBar once and close the warning. Do not move the app to the Trash.
2. Open **System Settings > Privacy & Security** and scroll down to **Security**.
3. Next to the message about JerryUsageBar, click **Open Anyway** and confirm.

You can compare the download with the SHA-256 checksum in the release notes first:

```sh
shasum -a 256 ~/Downloads/JerryUsageBar-0.1.0.dmg
```

## Uninstall

1. Click the app in the menu bar, click Jerry, then **Uninstall…**, and confirm. This removes the `statusLine` entry, or puts your earlier one back. Your other settings stay as they are.
2. Click **Quit** and move JerryUsageBar to the Trash.
3. To remove its data too, delete these two folders. The first one contains the backup of your settings.
   - `~/Library/Application Support/JerryUsageBar`
   - `~/Library/Containers/com.stana.JerryUsageBar`

Do step 1 first. If you only delete the app, the entry stays in your Claude Code settings.

## Build from source

The app was built with Xcode 27.2; older versions are not tested. No developer account is needed. In the project folder, run:

```sh
xcodebuild -project JerryUsageBar.xcodeproj -scheme JerryUsageBar -configuration Release -derivedDataPath .build/release build
open .build/release/Build/Products/Release/JerryUsageBar.app
```

To run the tests:

```sh
xcodebuild test -project JerryUsageBar.xcodeproj -scheme JerryUsageBarTests -destination 'platform=macOS' -derivedDataPath .build/tests
```

## Known limitations

- The numbers update only while Claude Code is in use. Usage somewhere else, such as on claude.ai, shows up the next time Claude Code reports your limits.
- After a limit resets, the app shows "–" until Claude Code sends new numbers. It does not guess.
- With several Claude Code sessions open, the last one to report wins, so older numbers can appear for a moment.
- If `~/.claude/settings.json` is a link to another file or is not valid JSON, the app does not change it and tells you why.
- Settings in a different folder than `~/.claude` are not supported.
- Tested only on macOS 27 on a Mac with Apple silicon. The app is also built for Intel Macs and for macOS 14 and newer, but not tested there.

## License

[MIT](LICENSE)
