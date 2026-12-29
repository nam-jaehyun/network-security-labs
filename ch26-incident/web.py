"""한 주소의 웹 요청을 시각 순서로 보여 준다. 같은 요청이 이어지면 한 줄로 묶는다. usage: python3 web.py 203.0.113.50"""
import sys
from logs import *
R = sorted((r["ts"], f"{r['method']} {r['uri']} → {r['status_code']}", num(r["request_body_len"]), r["user_agent"]) for r in rows("case", "http") if r["id.orig_h"] == sys.argv[1]); i = 0
while i < len(R):
    j = i
    while j + 1 < len(R) and R[j + 1][1] == R[i][1]: j += 1
    print(f"{hm(R[i][0])}  {R[i][1]:<26} 본문 {R[i][2]:>5,}바이트" + (f"  ({hm(R[j][0])}까지 {j - i + 1}번)" if j > i else "")); i = j + 1
print("User-Agent:", ", ".join(sorted({x[3] for x in R})))
