# Clock with a Google Calendar agenda

Omarchy's bar clock with your Google Calendar in its popup: a dot on every day that has meetings, and
the meetings of the day you click.

The calendar comes from [omeetingbar](https://github.com/lucarlig/omeetingbar-rs), a small Rust program
that also runs the meeting bar. Nothing keeps running between two looks at the calendar, and one Google
login serves both. This plugin needs no Evolution Data Server and no Python.

## Setup

1. Install [omeetingbar](https://github.com/lucarlig/omeetingbar-rs#setup) and sign in to Google as its
   README says. `omeetingbar agenda 2026-01-01` should print your meetings.
2. Install the clock in place of Omarchy's:

```bash
git clone git@github.com:lucarlig/omarchy-clock.git ~/.config/omarchy/plugins/luca.clock
omarchy plugin enable luca.clock --after omarchy.clock
omarchy plugin disable omarchy.clock
```

To update, run `git pull` in `~/.config/omarchy/plugins/luca.clock`. The bar reloads the clock itself.

## Run and test

```bash
omarchy-shell omarchy.clock toggle          # open or close the popup
omarchy plugin validate .
omarchy agent look plugin .                 # a picture of the clock and its QML errors
```

## What differs from Omarchy's clock

- `GoogleEvents.qml` reads the meetings of the six weeks on screen.
- `Panel.qml` marks days with meetings, lets you click a day, and lists its meetings.

`BarWidget.qml`, `Model.js` and `WallClock.qml` are Omarchy's own, so new versions can be copied over.

## License

MIT, see [LICENSE](LICENSE). Most of the code is from [Omarchy](https://github.com/omacom/omarchy).
