"""Read enabled Google calendars from the existing desktop account."""

from collections import defaultdict
from datetime import date, datetime, time, timedelta, timezone
import json
import sys

import gi

gi.require_version("EDataServer", "1.2")
gi.require_version("ECal", "2.0")
gi.require_version("ICalGLib", "4.0")
from gi.repository import ECal, EDataServer as EDS, GLib, ICalGLib

DAY = timedelta(days=1)
MAX_OCCURRENCES = 1000


def google_sources(registry):
    collection = EDS.SOURCE_EXTENSION_COLLECTION
    accounts = {
        source.get_uid()
        for source in registry.list_sources(collection)
        if source.get_extension(collection).get_backend_name() == "google"
    }
    return [
        source
        for source in registry.list_sources(EDS.SOURCE_EXTENSION_CALENDAR)
        if source.get_parent() in accounts and registry.check_enabled(source)
    ]


def date_of(value):
    return date(value.get_year(), value.get_month(), value.get_day())


def local_instant(value):
    zone = value.get_timezone()
    if zone is None:
        # Floating iCalendar times use the local wall clock.
        return datetime.combine(
            date_of(value),
            time(value.get_hour(), value.get_minute(), min(value.get_second(), 59)),
        ).astimezone()
    return datetime.fromtimestamp(value.as_timet_with_zone(zone), timezone.utc).astimezone()


def occurrence(component, start, end):
    if component.get_status() == ICalGLib.PropertyStatus.CANCELLED:
        return None
    title = " ".join((component.get_summary() or "").split())[:240]
    uid = component.get_uid() or ""
    if start.is_date():
        first = date_of(start)
        until = max(date_of(end), first + DAY)
        return (uid, first, until, "", title)

    begins = local_instant(start)
    finishes = max(local_instant(end), begins)
    last = max(begins.date(), (finishes - timedelta(microseconds=1)).date())
    return (uid, begins.date(), last + DAY, begins.isoformat(), title)


def collect(client, first, until):
    occurrences = []
    skipped = False

    def add(component, start, end, *_):
        nonlocal skipped
        try:
            event = occurrence(component, start, end)
            if event is not None:
                occurrences.append(event)
        except (AttributeError, OverflowError, TypeError, ValueError):
            skipped = True
        return len(occurrences) < MAX_OCCURRENCES

    start_epoch = int(datetime.combine(first, time.min).timestamp())
    end_epoch = int(datetime.combine(until, time.min).timestamp())
    client.generate_instances_sync(start_epoch, end_epoch, None, add, None)
    if not occurrences:
        # Enumeration can silently return nothing when a calendar is offline.
        lo = datetime.fromtimestamp(start_epoch, timezone.utc).strftime("%Y%m%dT%H%M%SZ")
        hi = datetime.fromtimestamp(end_epoch, timezone.utc).strftime("%Y%m%dT%H%M%SZ")
        client.get_object_list_as_comps_sync(
            f'(occur-in-time-range? (make-time "{lo}") (make-time "{hi}"))', None
        )
    return occurrences, skipped or len(occurrences) == MAX_OCCURRENCES


def agenda(first, refresh):
    until = first + timedelta(days=42)
    registry = EDS.SourceRegistry.new_sync(None)
    sources = google_sources(registry)
    if not sources:
        return {"status": "disconnected", "days": {}}

    successful = 0
    partial = False
    occurrences = set()
    for source in sources:
        try:
            client = ECal.Client.connect_sync(source, ECal.ClientSourceType.EVENTS, 4, None)
            if refresh:
                try:
                    client.refresh_sync(None)
                except GLib.Error:
                    partial = True
            found, skipped = collect(client, first, until)
        except GLib.Error:
            partial = True
            continue
        occurrences.update(found)
        successful += 1
        partial |= skipped

    days = defaultdict(list)
    for _, start, end, instant, title in sorted(occurrences, key=lambda e: (e[1], e[3], e[4])):
        day = max(start, first)
        while day < min(end, until):
            days[day.isoformat()].append({
                "title": title,
                "time": instant if day == start else "",
                "allDay": not instant,
            })
            day += DAY
    status = "partial" if partial else "ok"
    return {"status": status if successful else "unavailable", "days": days}


if __name__ == "__main__":
    try:
        result = agenda(date.fromisoformat(sys.argv[1]), "--refresh" in sys.argv[2:])
    except (GLib.Error, IndexError, ValueError, OverflowError):
        result = {"status": "unavailable", "days": {}}
    print(json.dumps(result, ensure_ascii=False))
