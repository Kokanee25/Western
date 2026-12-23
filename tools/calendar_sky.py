#!/usr/bin/env python3
"""The real 1882 sky over the valley, for config/calendar.json's `sky` (#1832; plan B, #2085).

  pip install ephem            # (once; the game never needs it, only this table's maker)
  python3 tools/calendar_sky.py [--check]

Writes the sun's and the moon's risings and settings, and the moon's quarters, from a month
before day 1 to the end of 1882, for the valley (37.3 N, 107.9 W, docs/story/CALENDAR.md) in the
town's own local mean time (canon W6: no standard time till November 1883: UTC - 107.9/15 h).
Times are hours from day 1's midnight (Saturday 24 June 1882), so day d's hour h is
(d - 1) * 24 + h. Rising and setting are the sun's or the moon's upper limb on a flat horizon
with the standard refraction (ephem's -0:34 and the moon's own semidiameter): the valley's
ridges aren't counted. --check prints the dates CALENDAR.md names and changes nothing.

The ephemeris is PyEphem's (Brandon Rhodes, LGPL; the library is only run here, nothing of it
is in the game: its output is data, the real sky's times).
"""
import argparse
import datetime as dt
import json
import os
import sys

LAT, LON = "37.3", "-107.9"
OFFSET_H = 107.9 / 15.0
DAY1 = dt.datetime(1882, 6, 24)
FROM = dt.datetime(1882, 5, 24)
TO = dt.datetime(1883, 1, 1)
OUT = os.path.join(os.path.dirname(__file__), "..", "config", "calendar.json")


def hours(e, ephem):
    """Hours from day 1's local midnight to the ephem date `e` (UTC)."""
    local = ephem.Date(e).datetime() - dt.timedelta(hours=OFFSET_H)
    return round((local - DAY1).total_seconds() / 3600.0, 3)


def events(ephem, body, rising):
    o = ephem.Observer()
    o.lat, o.lon, o.pressure, o.horizon = LAT, LON, 0, "-0:34"
    o.date = ephem.Date(FROM + dt.timedelta(hours=OFFSET_H))
    end = ephem.Date(TO + dt.timedelta(hours=OFFSET_H))
    out = []
    while True:
        try:
            e = o.next_rising(body) if rising else o.next_setting(body)
        except (ephem.AlwaysUpError, ephem.NeverUpError):
            o.date = ephem.Date(o.date + 1)
            continue
        if e > end:
            return out
        out.append(hours(e, ephem))
        o.date = ephem.Date(e + ephem.minute)


def quarters(ephem):
    out = []
    for phase, f in ((0.0, ephem.next_new_moon), (0.25, ephem.next_first_quarter_moon),
                     (0.5, ephem.next_full_moon), (0.75, ephem.next_last_quarter_moon)):
        d = ephem.Date(FROM - dt.timedelta(days=30))
        while True:
            d = f(d)
            if d > ephem.Date(TO + dt.timedelta(days=30)):
                break
            out.append([hours(d, ephem), phase])
            d = ephem.Date(d + 1)
    return sorted(out)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    try:
        import ephem
    except ImportError:
        sys.exit("calendar_sky.py: pip install ephem")
    sky = {
        "_doc": "Made by tools/calendar_sky.py (PyEphem): hours from day 1's local midnight (Saturday 24 June 1882), the valley's local mean time (W6). Don't edit by hand.",
        "from": FROM.strftime("%Y-%m-%d"), "to": TO.strftime("%Y-%m-%d"),
        "sun_rise": events(ephem, ephem.Sun(), True), "sun_set": events(ephem, ephem.Sun(), False),
        "moon_rise": events(ephem, ephem.Moon(), True), "moon_set": events(ephem, ephem.Moon(), False),
        "quarters": quarters(ephem),
    }
    if a.check:
        for name in ("sun_rise", "sun_set", "moon_rise", "moon_set"):
            near = [h for h in sky[name] if -1.0 <= h < 48.0]
            print(name, ["day %d %02d:%02d" % (h // 24 + 1, int(h % 24), round(h % 1 * 60) % 60) for h in near])
        return
    with open(OUT) as f:
        cal = json.load(f)
    cal["sky"] = sky
    with open(OUT, "w") as f:
        json.dump(cal, f, indent=1)
        f.write("\n")
    print("calendar_sky.py: %d sun, %d moon events, %d quarters" % (
        len(sky["sun_rise"]) * 2, len(sky["moon_rise"]) + len(sky["moon_set"]), len(sky["quarters"])))


if __name__ == "__main__":
    main()
