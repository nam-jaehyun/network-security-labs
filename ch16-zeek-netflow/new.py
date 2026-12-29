"""어제(day1)에는 없던 연결을 오늘(day2)에서 찾는다. 고객의 주소는 매일 바뀌므로 내부에서 시작한 연결만 본다. usage: python3 new.py"""
import sys
def pairs(day):
    F, S = [], {}
    for l in open(f"log/{day}/conn.log", encoding="utf-8"):
        c = l.rstrip("\n").split("\t")
        if c[0] == "#fields": F = c[1:]
        if l[0] == "#": continue
        r = dict(zip(F, c))
        if r["id.orig_h"].startswith("172.16."): k = (r["id.orig_h"], r["id.resp_h"], r["id.resp_p"]); n = S.setdefault(k, [0, 0, 0]); n[0] += 1; n[1] += int(r["orig_bytes"].replace("-", "0")); n[2] += int(r["resp_bytes"].replace("-", "0"))
    return S
a, b = pairs("day1"), pairs("day2"); print(f"내부에서 시작한 연결의 종류: 어제 {len(a)}가지, 오늘 {len(b)}가지")
for k, (n, u, d) in b.items():
    if k not in a: print(f"처음 관찰: {k[0]} → {k[1]}:{k[2]}  {n}번, 보냄 {u:,}, 받음 {d:,}")
