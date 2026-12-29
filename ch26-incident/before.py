"""정한 시각까지 웹에 접속한 외부 주소를 모아, 실패(4xx)가 많은 순서로 네 개 보여 준다. usage: python3 before.py 01:32:00"""
import sys
from logs import *
S = {}
for r in rows("case", "http"):
    if not r["id.orig_h"].startswith("172.16.") and hm(r["ts"]) < sys.argv[1]: s = S.setdefault(r["id.orig_h"], [0, 0, set(), set()]); s[0] += 1; s[1] += r["status_code"].startswith("4"); s[2].add(r["uri"].split("?")[0]); s[3].add(r["user_agent"])
print(f"{sys.argv[1]}까지 웹에 접속한 외부 주소 {len(S)}개")
for ip, s in sorted(S.items(), key=lambda x: -x[1][1])[:4]: print(f"{ip:<15} 요청 {s[0]:>2}번  실패 {s[1]:>2}번  경로 {len(s[2])}개  {', '.join(s[3])}")
