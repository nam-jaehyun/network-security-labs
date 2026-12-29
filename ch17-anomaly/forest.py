"""PC의 하루를 특징 다섯 개로 바꾸고, 평일 5일로 학습한 모델(Isolation Forest)로 8일째의 PC 20대에 이상 점수를 매긴다.
usage: python3 forest.py [이상 비율(contamination), 기본 0.05]"""
import csv, statistics as st, sys
from sklearn.ensemble import IsolationForest
NAME = ["연결 수", "보낸 MB", "목적지 수", "DNS 이름 수", "이름의 평균 길이"]; D = {}
def day(t): return min(7, int(float(t) // 86400))
for x in csv.DictReader(open("conn.csv")):
    if x["src"].startswith("172.16.20."): d = D.setdefault((x["src"], day(x["t"])), [0, 0, set(), set(), []]); d[0] += 1; d[1] += int(x["up"]) / 1e6; d[2].add(x["dst"])
for x in csv.DictReader(open("dns.csv")): d = D.setdefault((x["src"], day(x["t"])), [0, 0, set(), set(), []]); d[3].add(x["name"]); d[4].append(len(x["name"]))
F = {k: [d[0], d[1], len(d[2]), len(d[3]), st.mean(d[4] or [0])] for k, d in D.items()}
train = [v for k, v in F.items() if k[1] < 5]; q = float(sys.argv[1]) if len(sys.argv) > 1 else 0.05
m = IsolationForest(n_estimators=300, contamination=q, random_state=0).fit(train); today = sorted((m.decision_function([v])[0], k[0], v) for k, v in F.items() if k[1] == 7)
mean, sd = [st.mean(c) for c in zip(*train)], [st.stdev(c) for c in zip(*train)]; hit = [t for t in today if t[0] < 0]
print(f"평일 5일 × PC 20대 = {len(train)}줄로 학습했다. 8일째 PC {len(today)}대 중 {len(hit)}대를 이상으로 판정했다")
for s, ip, v in hit[:6]: z = [(a - b) / c for a, b, c in zip(v, mean, sd)]; i = max(range(5), key=lambda j: abs(z[j])); print(f"{ip}  점수 {s:+.3f}   가장 다른 특징: {NAME[i]} {v[i]:.1f} (학습 평균 {mean[i]:.1f})")
