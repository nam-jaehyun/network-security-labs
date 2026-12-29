"""플로 기록을 1분 단위로 요약한다. usage: python3 minute.py flows.csv"""
import collections, csv, sys
M = collections.OrderedDict()
for r in csv.DictReader(open(sys.argv[1])):
    d = M.setdefault(r["minute"], dict(flow=0, src=set(), mb=0, syn=0)); d["flow"] += 1; d["src"].add(r["src"]); d["mb"] += int(r["bytes"]) / 1e6; d["syn"] += r["flags"] == "S"
print(f"{'time':5} {'flows':>7} {'sources':>9} {'Mbps':>7} {'SYN-only':>10}")
for m, d in M.items(): print(f"{m} {d['flow']:7} {len(d['src']):9} {d['mb'] * 8 / 60:7.1f} {d['syn']:10}")
