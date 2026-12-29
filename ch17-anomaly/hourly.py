"""8일째의 시간대별 연결 수를 앞의 7일과 비교해 z-score를 계산한다. usage: python3 hourly.py mean | hour   mean: 하루 전체의 평균, hour: 같은 시각의 평균(기본)"""
import csv, statistics as st, sys
N = [[0] * 24 for _ in range(8)]
for x in csv.DictReader(open("conn.csv")):
    if x["dst"] == "172.16.10.10": t = float(x["t"]); N[min(7, int(t // 86400))][int(t % 86400 // 3600)] += 1
mode = sys.argv[1] if len(sys.argv) > 1 else "hour"
every = [v for d in N[:7] for v in d]; hits = []
for h in range(24):
    ref = every if mode == "mean" else [N[d][h] for d in range(7)]; m, s = st.mean(ref), st.stdev(ref); z = (N[7][h] - m) / s
    if abs(z) > 3: hits.append(h); print(f"{h:02d}시 {N[7][h]:>5}건   평균 {m:.1f}건, 표준편차 {s:.2f}건   z-score {z:+.1f}")
print("기준: " + ("하루 전체의 평균" if mode == "mean" else "같은 시각의 평균") + f", z-score의 절댓값이 3을 넘은 시간 {len(hits)}개")
