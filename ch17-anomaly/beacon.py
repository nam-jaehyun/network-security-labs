"""8일째에 간격이 일정한 연결을 찾는다. 변동 계수 = 간격의 표준편차 / 간격의 평균. usage: python3 beacon.py [--new]   --new: 앞의 7일에 없던 목적지만"""
import csv, statistics as st, sys
T, old = {}, set()
for x in csv.DictReader(open("conn.csv")):
    t, k = float(x["t"]), (x["src"], x["dst"])
    if not x["src"].startswith("172.16."): continue
    if t < 7 * 86400: old.add(x["dst"])
    else: T.setdefault(k, []).append(t)
R = []
for k, t in T.items():
    if len(t) < 20: continue
    g = [b - a for a, b in zip(t, t[1:])]; m = st.mean(g); R.append((st.stdev(g) / m, k, len(t), m))
R = [x for x in sorted(R) if x[0] < 0.3 and ("--new" not in sys.argv or x[1][1] not in old)]
print(f"간격이 일정한 쌍 {len(R)}개")
for j, (s, d), n, m in R[:6]: print(f"{s} → {d:<15} {n:>4}번  평균 간격 {m:3.0f}초  변동 계수 {j:.2f}")
