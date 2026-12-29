"""8일째의 DNS 질의를 기기와 도메인으로 묶어 이름의 길이, 엔트로피, 고유한 이름 수를 본다. usage: python3 dnslen.py"""
import csv, math, statistics as st
from collections import Counter
G = {}
for x in csv.DictReader(open("dns.csv")):
    if float(x["t"]) >= 7 * 86400: p = x["name"].split("."); G.setdefault((x["src"], ".".join(p[-3:])), []).append(".".join(p[:-3]) or p[0])
def ent(s): c = Counter(s); return -sum(v / len(s) * math.log2(v / len(s)) for v in c.values()) if s else 0
R = sorted(((len(set(v)), st.mean(map(len, v)), st.mean(map(ent, v)), k) for k, v in G.items()), reverse=True)
print("고유한 이름 수  평균 길이  엔트로피   기기 → 도메인")
for n, l, e, k in R[:4]: print(f"{n:>14}  {l:>9.0f}  {e:>8.1f}   {k[0]} → {k[1]}")
