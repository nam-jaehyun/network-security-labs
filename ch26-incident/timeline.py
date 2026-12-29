"""여러 로그에서 침해지표와 새 연결만 골라 시각 순서로 한 표에 모은다. 반복되는 것은 한 줄로 묶는다. usage: python3 timeline.py ioc.txt"""
import sys
from logs import *
W = {l.split()[0] for l in open(sys.argv[1]) if l.strip() and not l.startswith("172.16.")}; E = []; known = {(r["id.orig_h"], r["id.resp_h"], r["id.resp_p"]) for r in rows("before", "conn")}
for r in rows("case", "http"):
    if r["id.orig_h"] in W: E.append((r["ts"], "HTTP", r["id.orig_h"], f"{r['method']} {r['uri'] if r['status_code'] != '404' else '없는 경로'} → {r['status_code']}"))
for r in rows("case", "dns"):
    if r["query"] in W: E.append((r["ts"], "DNS ", r["id.orig_h"], f"{r['query']} = {r['answers']}"))
for r in rows("case", "conn"):
    k = (r["id.orig_h"], r["id.resp_h"], r["id.resp_p"]); up, dn = num(r["orig_bytes"]), num(r["resp_bytes"])
    if k[0].startswith("172.16.") and k not in known and r["service"] != "dns": E.append((r["ts"], "연결", k[0], f"내부 서버의 {k[2]}번 포트 스캔" if up + dn == 0 and k[1].startswith("172.16.") else f"{k[1]}:{k[2]} 보냄 {up:,} 받음 {dn:,}"))
G = {}
for t, *k in sorted(E): G.setdefault(tuple(k), []).append(t)
for k, t in sorted(G.items(), key=lambda x: x[1][0]): print(f"{hm(t[0])}  {k[0]}  {k[1]:<13} {k[2]}" + (f"   ({hm(t[-1])}까지 {len(t)}번)" if len(t) > 1 else ""))
