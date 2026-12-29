import os
import re


def zone_place():
    """rough coordinates of the time zone's main city: good enough for sunrise, and nobody has to be asked"""
    try:
        zone = os.path.realpath("/etc/localtime").split("/zoneinfo/")[1]
        for tab in ("zone.tab", "zone1970.tab"):
            with open("/usr/share/zoneinfo/" + tab, encoding="utf-8") as f:
                for line in f:
                    part = line.split("\t")
                    if len(part) > 2 and part[2].strip() == zone:
                        def deg(t):
                            sign, d = (-1 if t[0] == "-" else 1), t[1:]
                            n = len(d) - (2 if len(d) < 6 else 4)
                            return sign * (int(d[:n]) + int(d[n:n + 2]) / 60)
                        a, b = re.match(r"([+-]\d+)([+-]\d+)", part[1]).groups()
                        return {"lat": round(deg(a), 2), "lon": round(deg(b), 2)}
    except (OSError, IndexError, ValueError, AttributeError):
        pass
    return {}
