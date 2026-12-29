"""침해지표(주소나 도메인)가 나타난 내부 기기를 모두 찾는다. 연결과 DNS 조회를 따로 센다. usage: python3 scope.py 203.0.113.77 files.example.net"""
import sys
from logs import *
for w in sys.argv[1:]:
    S = {}
    for n, who, what in (("conn", "id.orig_h", "id.resp_h"), ("conn", "id.resp_h", "id.orig_h"), ("dns", "id.orig_h", "query"), ("dns", "id.orig_h", "answers")):
        for r in rows("case", n):
            if w in r[what].split(",") and r[who].startswith("172.16."): S.setdefault((r[who], "연결" if n == "conn" else "DNS 조회"), []).append(r["ts"])
    for (h, k), t in sorted(S.items()): print(f"{w:<18} {h:<13} {k} {len(t)}번 ({hm(min(t))}부터)")
    if not S: print(f"{w:<18} 없음")
