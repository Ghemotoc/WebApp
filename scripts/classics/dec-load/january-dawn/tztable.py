"""midnight(code): the UTC moment when the LAST zone of the country reaches 1 Jan 2027 00:00 (zone.tab, zoneinfo)."""
import csv, datetime, os
from zoneinfo import ZoneInfo
UTC = datetime.timezone.utc
R = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/country-rules.csv')
CODES = [r['country_code'] for r in csv.DictReader(open(R, encoding='utf-8'))]
zones = {}
for l in open('/usr/share/zoneinfo/zone.tab'):
    if l.startswith('#'): continue
    f = l.rstrip('\n').split('\t'); zones.setdefault(f[0], []).append(f[2])
AOE = datetime.datetime(2027, 1, 1, 12, 0, tzinfo=UTC)   # UTC-12, the last place on earth
US_GROUP = {'US', 'AS', 'GU', 'MP', 'PR', 'VI'}   # UM waits with the UTC-12 places
DOUBT = {'UM': 'Baker and Howland Islands (UTC-12, no tz zone)', 'AQ': 'Antarctica: no legal time'}
zones_extra = {'XK': ['Europe/Belgrade']}
def _m(code):
    zs = zones.get(code) or zones_extra.get(code)
    if code in DOUBT or not zs: return AOE
    return max(datetime.datetime(2027, 1, 1, tzinfo=ZoneInfo(z)).astimezone(UTC) for z in zs)
MID = {c: _m(c) for c in CODES}
g = max(MID[c] for c in US_GROUP)          # the US and its territories open together, at the group's last midnight
for c in US_GROUP: MID[c] = g
def not_yet(t):
    """countries where it is still 31 December at UTC moment t"""
    return {c for c, m in MID.items() if t < m}
if __name__ == '__main__':
    import collections
    by = collections.defaultdict(list)
    for c, m in MID.items(): by[m.strftime('%H:%M')].append(c)
    for k in sorted(by): print(k, len(by[k]), ' '.join(sorted(by[k])))
    print('no zone:', sorted(c for c in CODES if c not in zones))
