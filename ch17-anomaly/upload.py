"""PC마다 8일째에 외부로 보낸 양을 자신의 평일(1~5일째) 평균, 동료의 중앙값과 비교한다. usage: python3 upload.py"""
import csv, statistics as st
U = {}
for x in csv.DictReader(open("conn.csv")):
    if x["src"].startswith("172.16.20."): U.setdefault(x["src"], [0] * 8)[min(7, int(float(x["t"]) // 86400))] += int(x["up"]) / 1e6
med = st.median(v[7] for v in U.values()); print(f"8일째 PC {len(U)}대의 중앙값 {med:.2f}MB")
for k, v in sorted(U.items(), key=lambda a: -a[1][7])[:3]: w = v[:5]; print(f"{k}   평일 평균 {st.mean(w):.2f}MB   8일째 {v[7]:8.2f}MB   평일의 {v[7] / st.mean(w):6.1f}배, 동료의 {v[7] / med:6.1f}배")
