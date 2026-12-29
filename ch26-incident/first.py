"""전날에는 없던 연결을 출발지·목적지·포트별로 한 줄씩 모은다. usage: python3 first.py [연결을 시작한 주소]"""
import sys
from logs import *
def pairs(day):
    S = {}
    for r in rows(day, "conn"):
        if r["id.orig_h"].startswith("172.16."): k = (r["id.orig_h"], r["id.resp_h"], r["id.resp_p"]); n = S.setdefault(k, [r["ts"], r["ts"], 0, 0, 0]); n[0], n[1] = min(n[0], r["ts"]), max(n[1], r["ts"]); n[2] += 1; n[3] += num(r["orig_bytes"]); n[4] += num(r["resp_bytes"])
    return S
a, b = pairs("before"), pairs("case")
for k, v in sorted(b.items(), key=lambda x: x[1][0]):
    if k not in a and (len(sys.argv) < 2 or k[0] == sys.argv[1]): print(f"{hm(v[0])}~{hm(v[1])} {k[0]} → {k[1]}:{k[2]}  {v[2]}번  보냄 {v[3]:,}  받음 {v[4]:,}")
