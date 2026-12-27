# Agenda Clock

[![CI](https://github.com/lucarlig/omarchy-clock/actions/workflows/ci.yml/badge.svg)](https://github.com/lucarlig/omarchy-clock/actions/workflows/ci.yml)

[Omarchy](https://omarchy.org)'s bar clock with your Google Calendar in its popup: a dot on every day that
has meetings, and the meetings of the day you click. It is made to use very little RAM.

![The clock's popup with a month and the meetings of one day](preview.png)

The calendar comes from [omeetingbar](https://github.com/lucarlig/omeetingbar-rs), a small Rust program
that also runs a meeting bar. One Google login serves both.

## Why

A calendar in the bar usually comes from GNOME's calendar services (Evolution Data Server and GNOME
Online Accounts). They stay in memory all day, even when you never open the calendar. Measured on one
laptop (Apple M1 Pro, Arch Linux ARM) with one Google account:

| | GNOME's calendar services | Agenda Clock |
|---|---|---|
| Stays running | about 85 MB | 0 MB |
| While it reads the calendar | the same 85 MB | about 7 MB more, for two seconds |

With a GNOME login, its helper (about 25 MB) also starts for a moment when the login needs renewing.
The clock itself is Omarchy's own and uses what that one uses.

## Install

1. Install [omeetingbar](https://github.com/lucarlig/omeetingbar-rs#setup) and sign in to Google as its
   README says. `omeetingbar agenda 2026-01-01` should print your meetings. Without it this is Omarchy's
   normal clock.
2. Add the clock. It takes the place of Omarchy's own and keeps your time format. There is
   nothing to build:

```bash
omarchy plugin add https://github.com/lucarlig/omarchy-clock.git
omarchy plugin enable io.github.lucarlig.agenda-clock
```

To update, run `omarchy plugin update io.github.lucarlig.agenda-clock && omarchy restart shell`.

## Remove

```bash
omarchy plugin disable io.github.lucarlig.agenda-clock   # Omarchy's own clock comes back
omarchy plugin remove io.github.lucarlig.agenda-clock
```

## Dependencies

- Omarchy with its Quickshell bar
- [omeetingbar](https://github.com/lucarlig/omeetingbar-rs) 2.0 or later on your `PATH`, for the meetings

## Privacy

The clock runs `omeetingbar agenda DATE` when you open it, every five minutes while it is open, and when
you change the month. It makes no network requests of its own and stores nothing. omeetingbar only
reads your Google Calendar.

It reads at most 1 MB from that program and shows at most 50 meetings a day, so a huge calendar cannot
keep the shell busy.

## Run and test

```bash
omarchy-shell omarchy.clock toggle          # open or close the popup
omarchy plugin validate .
omarchy agent look plugin .                 # a picture of the clock and its QML errors
```

GitHub checks every push for secrets, a valid manifest and QML syntax.

## What differs from Omarchy's clock

- `GoogleEvents.qml` reads the meetings of the six weeks on screen.
- `Panel.qml` marks days with meetings, lets you click a day, and lists its meetings.

`BarWidget.qml`, `Model.js` and `WallClock.qml` are Omarchy's own, so new versions can be copied over.

## License

MIT, see [LICENSE](LICENSE). Most of the code is from [Omarchy](https://github.com/omacom/omarchy).
