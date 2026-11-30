# Calendar Wallpaper

![Calendar Wallpaper in demo mode](docs/screenshot.png)

A live desktop wallpaper for Windows that shows a clock, your current and next meeting, today's agenda and the coming days from Google Calendar.

It runs on stock Windows PowerShell 5.1 and needs no admin rights. The wallpaper itself is displayed by [Lively Wallpaper](https://www.rocksdanister.com/lively/).

## How it works

`app/server.ps1` starts a small local server on `http://localhost:8765/` (loopback only). It serves `app/index.html` and proxies your calendars' iCal feeds, because the page can't fetch them directly due to CORS. iCal parsing is done by [ical.js](https://github.com/kewisch/ical.js); its license is in `app/vendor/ical.LICENSE.txt`.

The UI is in Russian.

## Project layout

```
app/          the wallpaper itself: server.ps1, index.html, vendor/ (ical.js)
setup/        install.cmd / uninstall.cmd and their PowerShell scripts
examples/     config.example.json, the config template
docs/         screenshot
config.json   your local config with secret links (created on first install, not committed)
```

## Installation

1. **Config.** Copy `examples/config.example.json` to `config.json` in the project root. You can skip this step: `setup/install.cmd` creates the file on first run.

2. **Calendar link.** In Google Calendar on the web: gear icon → Settings → pick your calendar on the left → "Integrate calendar" → "Secret address in iCal format" → copy it.
   Open `config.json` and paste the link in place of `PASTE_SECRET_ICAL_URL_HERE`.

   > ⚠️ The link is secret: anyone who has it can read your calendar. `config.json` is listed in `.gitignore` and never gets committed. Don't put the link into `examples/config.example.json` or any other tracked file. If it leaks, reset it in the same Google Calendar settings section ("Reset").

   Multiple calendars: add more `{ ... }` blocks to the `calendars` array, each with its own `name`, `color` and `url`.
   Set `email` to your address to hide events you have declined.

3. **Run `setup/install.cmd`** (double-click). It enables autostart and opens the page in your browser so you can check it.

4. **Lively Wallpaper** (free, Microsoft Store) → "+" → paste `http://localhost:8765/` → apply.

## Settings

The `display` section of `config.json`:

| Option | Description |
|---|---|
| `weekDays` | how many days to show on the right (default 7, max 14) |
| `leftPaddingPx` | left padding in case desktop icons get in the way (e.g. 120) |

Top-level options: `port` (server port, default 8765) and `refreshMinutes` (how often calendars are re-downloaded).

Changes are picked up automatically within about 3 minutes, no restart needed. The exception is changing the port: run `setup/install.cmd` again after that.

## Misc

- Preview without a calendar: `http://localhost:8765/?demo`
- Uninstall: run `setup/uninstall.cmd`, then delete the folder.
- Moved the folder? Run `setup/install.cmd` again so autostart points to the new location.
