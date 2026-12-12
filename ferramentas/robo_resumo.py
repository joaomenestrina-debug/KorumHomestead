"""Compares the runs of ferramentas/robo.py: python ferramentas/robo_resumo.py [name ...]. The goals are the ones of
docs/plano-balanceamento.md §5."""
import collections
import glob
import json
import pathlib
import sys
import tempfile

groups = collections.defaultdict(list)
for path in glob.glob(str(pathlib.Path(tempfile.gettempdir()) / "korum_robo" / "robo_*.json")):
    run = json.load(open(path, encoding="utf-8"))
    groups[(run["name"], run["profile"])].append(run)


def mean(xs):
    xs = [x for x in xs if x is not None]
    return round(sum(xs) / len(xs), 1) if xs else None


def level(run, n):                                   # a level may be jumped inside one check
    return min((d for k, d in run["levels"].items() if int(k) >= n), default=None)


for (name, profile), runs in sorted(groups.items()):
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        continue
    print(f"== {name} {profile}: {len(runs)} runs, {sum(len(r['errors']) for r in runs)} errors")
    print("  day of Village", {n: mean([level(r, n) for r in runs]) for n in (10, 12, 20, 30, 45, 60)})
    print("  day of building", {b: mean([r["buildings"].get(b) for r in runs]) for b in ("workshop1", "inn1", "inn7")})
    gaps = []
    for r in runs:
        days = sorted(set(r["buildings"].values()))
        gaps.append(max(b - a for a, b in zip(days, days[1:])))
    print("  longest wait for a building", [round(g, 1) for g in gaps])
    last = max(int(d) for d in runs[0]["coins"])
    print("  coins kept at the end", [r["coins"][str(last)] for r in runs], "achievements", [len(r["ach"]) for r in runs],
          "followers", [len(r["followers"]) for r in runs], "extra", [r["stats"].get("extra") for r in runs])
    for band in ("20-29", "30-44", "45-59", "60"):
        line = []
        for what in ("coins", "xp"):
            total = collections.Counter()
            for r in runs:
                for k, v in r["stats"][what].get(band, {}).items():
                    k = {"seed": "herbs", "items": "workshop", "itemOrder": "workshop"}.get(k, k) if what == "coins" else k
                    if v > 0 or k == "herbs":
                        total[k] += v
            s = sum(total.values()) or 1
            line.append(f"{what} " + ", ".join(f"{k} {v / s:.0%}" for k, v in total.most_common(4)))
        print(f"  {band}: " + " | ".join(line))
    print("  missing", runs[0]["missing"])
