# Calendar Wallpaper

A live desktop wallpaper for Windows that shows a clock, your current and next meeting, today's agenda and the coming days from Google Calendar.

It runs on stock Windows PowerShell 5.1 and needs no admin rights. The wallpaper itself is displayed by [Lively Wallpaper](https://www.rocksdanister.com/lively/).

## How it works

`server.ps1` starts a small local server on `http://localhost:8765/` (loopback only). It serves `index.html` and proxies your calendars' iCal feeds, because the page can't fetch them directly due to CORS. iCal parsing is done by [ical.js](https://github.com/kewisch/ical.js); its license is in `ical.LICENSE.txt`.

The UI is in Russian.

## Installation

1. **Config.** Copy `config.example.json` to `config.json`. You can skip this step: `install.cmd` creates the file on first run.

2. **Calendar link.** In Google Calendar on the web: gear icon → Settings → pick your calendar on the left → "Integrate calendar" → "Secret address in iCal format" → copy it.
   Open `config.json` and paste the link in place of `PASTE_SECRET_ICAL_URL_HERE`.

   > ⚠️ The link is secret: anyone who has it can read your calendar. `config.json` is listed in `.gitignore` and never gets committed. Don't put the link into `config.example.json` or any other tracked file. If it leaks, reset it in the same Google Calendar settings section ("Reset").

   Multiple calendars: add more `{ ... }` blocks to the `calendars` array, each with its own `name`, `color` and `url`.
   Set `email` to your address to hide events you have declined.

3. **Run `install.cmd`** (double-click). It enables autostart and opens the page in your browser so you can check it.

4. **Lively Wallpaper** (free, Microsoft Store) → "+" → paste `http://localhost:8765/` → apply.

## Settings

The `display` section of `config.json`:

| Option | Description |
|---|---|
| `weekDays` | how many days to show on the right (default 7, max 14) |
| `leftPaddingPx` | left padding in case desktop icons get in the way (e.g. 120) |

Top-level options: `port` (server port, default 8765) and `refreshMinutes` (how often calendars are re-downloaded).

Changes are picked up automatically within about 3 minutes, no restart needed. The exception is changing the port: run `install.cmd` again after that.

## Misc

- Preview without a calendar: `http://localhost:8765/?demo`
- Uninstall: run `uninstall.cmd`, then delete the folder.
