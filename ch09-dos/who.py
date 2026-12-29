"""한 구간의 플로를 프로토콜과 포트로 묶어 많은 순서로 보여 준다. usage: python3 who.py flows.csv 10:03"""
import collections, csv, sys
C = collections.defaultdict(lambda: [0, set(), 0, 0])
for r in csv.DictReader(open(sys.argv[1])):
    if r["minute"] != sys.argv[2]: continue
    k = f"udp src port {r['sport']}" if r["proto"] == "udp" else f"tcp dst port {r['dport']} {'SYN only' if r['flags'] == 'S' else 'established'}"
    c = C[k]; c[0] += 1; c[1].add(r["src"]); c[2] += int(r["bytes"]); c[3] += int(r["packets"])
for k, (n, s, b, p) in sorted(C.items(), key=lambda x: -x[1][0])[:4]: print(f"{k:28}  플로 {n:4}  출발지 {len(s):4}  패킷당 {b / p:5.0f}바이트  출발지당 {n / len(s):4.1f}개")
